package com.example.demo.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

@Service
public class EmailService {

    private static final Logger log = LoggerFactory.getLogger(EmailService.class);

    private final JavaMailSender mailSender;
    private final String fromAddress;

    public EmailService(
        @Autowired(required = false) JavaMailSender mailSender,
        @Value("${spring.mail.username:noreply@structra.app}") String fromAddress
    ) {
        this.mailSender = mailSender;
        this.fromAddress = fromAddress;
    }

    public void sendOtpEmail(String toEmail, String otp, String subject, String bodyPrefix) {
        if (mailSender == null) {
            // Fallback for local development when SMTP is not configured
            log.info("[DEV OTP] To: {} | Subject: {} | OTP: {}", toEmail, subject, otp);
            return;
        }

        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(fromAddress);
        message.setTo(toEmail);
        message.setSubject(subject);
        message.setText(bodyPrefix + "\n\nYour verification code is: " + otp + "\n\nThis code expires in 10 minutes.");
        mailSender.send(message);
    }
}
