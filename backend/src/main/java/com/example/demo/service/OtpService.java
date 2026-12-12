package com.example.demo.service;

import com.example.demo.entity.OtpPurpose;
import com.example.demo.entity.OtpVerification;
import com.example.demo.repository.OtpVerificationRepository;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.security.SecureRandom;
import java.time.LocalDateTime;

@Service
public class OtpService {

    private static final int OTP_EXPIRY_MINUTES = 10;
    private static final int MAX_ATTEMPTS = 5;
    private static final SecureRandom RANDOM = new SecureRandom();

    private final OtpVerificationRepository otpRepository;
    private final PasswordEncoder passwordEncoder;
    private final EmailService emailService;

    public OtpService(
        OtpVerificationRepository otpRepository,
        PasswordEncoder passwordEncoder,
        EmailService emailService
    ) {
        this.otpRepository = otpRepository;
        this.passwordEncoder = passwordEncoder;
        this.emailService = emailService;
    }

    @Transactional
    public void generateAndSendOtp(String email, OtpPurpose purpose) {
        String otp = String.format("%06d", RANDOM.nextInt(1_000_000));

        OtpVerification record = new OtpVerification();
        record.setEmail(email);
        record.setOtpHash(passwordEncoder.encode(otp));
        record.setPurpose(purpose);
        record.setExpiresAt(LocalDateTime.now().plusMinutes(OTP_EXPIRY_MINUTES));
        record.setVerified(false);
        record.setAttempts(0);

        otpRepository.save(record);

        String subject = purpose == OtpPurpose.REGISTER
            ? "Structra - Verify Your Email"
            : "Structra - Password Reset Code";
        String prefix = purpose == OtpPurpose.REGISTER
            ? "Use the code below to verify your email address for Structra registration."
            : "Use the code below to reset your Structra account password.";

        emailService.sendOtpEmail(email, otp, subject, prefix);
    }

    @Transactional(noRollbackFor = ResponseStatusException.class)
    public void verifyOtp(String email, String rawOtp, OtpPurpose purpose) {
        OtpVerification record = otpRepository
            .findTopByEmailAndPurposeOrderByCreatedAtDesc(email, purpose)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "No OTP request found for this email"
            ));

        if (record.isVerified()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "OTP has already been used"
            );
        }

        if (record.getExpiresAt().isBefore(LocalDateTime.now())) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "OTP has expired. Please request a new one."
            );
        }

        if (record.getAttempts() >= MAX_ATTEMPTS) {
            throw new ResponseStatusException(
                HttpStatus.TOO_MANY_REQUESTS,
                "Maximum OTP attempts exceeded. Please request a new code."
            );
        }

        if (!passwordEncoder.matches(rawOtp.trim(), record.getOtpHash())) {
            record.setAttempts(record.getAttempts() + 1);
            otpRepository.save(record);
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Invalid OTP code"
            );
        }

        record.setVerified(true);
        otpRepository.save(record);
    }
}
