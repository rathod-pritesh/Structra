package com.example.demo.service;

import com.example.demo.dto.*;
import com.example.demo.entity.AuthProvider;
import com.example.demo.entity.OtpPurpose;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.exception.AccountStatusException;
import com.example.demo.repository.UserRepository;
import com.example.demo.security.GoogleTokenVerifierService;
import com.example.demo.security.JwtService;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final OtpService otpService;
    private final GoogleTokenVerifierService googleTokenVerifierService;

    public AuthService(
        UserRepository userRepository,
        PasswordEncoder passwordEncoder,
        JwtService jwtService,
        OtpService otpService,
        GoogleTokenVerifierService googleTokenVerifierService
    ) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.otpService = otpService;
        this.googleTokenVerifierService = googleTokenVerifierService;
    }

    public Map<String, String> sendRegisterOtp(SendOtpRequest request) {
        String email = request.getEmail().trim().toLowerCase();

        if (userRepository.existsByEmail(email)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Email is already registered"
            );
        }

        otpService.generateAndSendOtp(email, OtpPurpose.REGISTER);

        return Map.of("message", "Verification OTP sent to email.");
    }

    public Map<String, String> verifyRegisterOtp(VerifyOtpRequest request) {
        String email = request.getEmail().trim().toLowerCase();

        otpService.verifyOtp(email, request.getOtp(), OtpPurpose.REGISTER);

        String verificationToken = jwtService.generateVerificationToken(email, OtpPurpose.REGISTER.name());

        return Map.of(
            "verificationToken", verificationToken,
            "message", "Email verified successfully."
        );
    }

    // user registration
    public UserResponse register(RegisterRequest request) {

        String email = request.getEmail().trim().toLowerCase();

        if (request.getVerificationToken() != null && !request.getVerificationToken().isBlank()) {
            if (!jwtService.isVerificationTokenValid(
                request.getVerificationToken(),
                email,
                OtpPurpose.REGISTER.name()
            )) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid or expired email verification token"
                );
            }
        }

        if (userRepository.existsByEmail(email)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Email is already registered"
            );
        }

        User user = new User();
        user.setName(request.getName().trim());
        user.setEmail(email);
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setAuthProvider(AuthProvider.LOCAL);
        user.setStatus(UserStatus.PENDING_ROLE_ASSIGNMENT);

        User savedUser = userRepository.save(user);

        return toUserResponse(savedUser);
    }

    public AuthResponse login(LoginRequest request) {

        String email = request.getEmail().trim().toLowerCase();

        User user = userRepository.findByEmail(email)
            .orElseThrow(() ->
                new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Invalid email or password"
                )
            );

        if (user.getPassword() == null || !passwordEncoder.matches(
            request.getPassword(),
            user.getPassword()
        )) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Invalid email or password"
            );
        }

        ensureActiveStatus(user);

        String token = jwtService.generateToken(user);

        return new AuthResponse(token, toUserResponse(user));
    }

    public Map<String, String> forgotPassword(SendOtpRequest request) {
        String email = request.getEmail().trim().toLowerCase();

        if (!userRepository.existsByEmail(email)) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "No account found with this email"
            );
        }

        otpService.generateAndSendOtp(email, OtpPurpose.RESET_PASSWORD);

        return Map.of("message", "Password reset OTP sent to email.");
    }

    @Transactional
    public Map<String, String> resetPassword(ResetPasswordRequest request) {
        String email = request.getEmail().trim().toLowerCase();

        User user = userRepository.findByEmail(email)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "No account found with this email"
            ));

        otpService.verifyOtp(email, request.getOtp(), OtpPurpose.RESET_PASSWORD);

        user.setPassword(passwordEncoder.encode(request.getNewPassword()));
        userRepository.save(user);

        return Map.of("message", "Password reset successfully.");
    }

    public GoogleAuthResult googleAuth(GoogleAuthRequest request) {
        GoogleTokenVerifierService.GoogleUserInfo googleUser =
            googleTokenVerifierService.verify(request.getIdToken());

        User existing = userRepository.findByEmail(googleUser.email()).orElse(null);

        if (existing == null) {
            User newUser = new User();
            newUser.setName(googleUser.name());
            newUser.setEmail(googleUser.email());
            newUser.setPassword(null);
            newUser.setAuthProvider(AuthProvider.GOOGLE);
            newUser.setStatus(UserStatus.PENDING_ROLE_ASSIGNMENT);

            User savedUser = userRepository.save(newUser);
            return new GoogleAuthResult(true, null, toUserResponse(savedUser));
        }

        ensureActiveStatus(existing);

        String token = jwtService.generateToken(existing);
        return new GoogleAuthResult(false, new AuthResponse(token, toUserResponse(existing)), null);
    }

    // get currently authenticated user's details
    public UserResponse getCurrentUser(String email) {

        User user = userRepository.findByEmail(email.trim().toLowerCase())
            .orElseThrow(() ->
                new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "User not found"
                )
            );

        return toUserResponse(user);
    }

    private void ensureActiveStatus(User user) {
        if (user.getStatus() == UserStatus.ACTIVE) {
            return;
        }

        String message = switch (user.getStatus()) {
            case PENDING_ROLE_ASSIGNMENT ->
                "Your account is pending role assignment by Admin.";
            case PENDING_APPROVAL ->
                "Your account is pending approval by " +
                (user.getApproverRole() != null ? user.getApproverRole() : "an approver") + ".";
            case DECLINED ->
                "Your account request has been declined.";
            default ->
                "Account is not active.";
        };

        throw new AccountStatusException(
            HttpStatus.FORBIDDEN,
            user.getStatus().name(),
            message
        );
    }

    private UserResponse toUserResponse(User user) {
        return new UserResponse(
            user.getId(),
            user.getName(),
            user.getEmail(),
            user.getRole() != null ? user.getRole().name() : null
        );
    }

    public record GoogleAuthResult(boolean created, AuthResponse authResponse, UserResponse createdUser) {
    }
}
