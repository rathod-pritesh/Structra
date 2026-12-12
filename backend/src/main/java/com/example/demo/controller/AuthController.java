package com.example.demo.controller;

import com.example.demo.dto.*;
import com.example.demo.service.*;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/auth")
public class AuthController {

    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    @PostMapping("/register/send-otp")
    public ResponseEntity<Map<String, String>> sendRegisterOtp(
        @Valid @RequestBody SendOtpRequest request
    ) {
        return ResponseEntity.ok(authService.sendRegisterOtp(request));
    }

    @PostMapping("/register/verify-otp")
    public ResponseEntity<Map<String, String>> verifyRegisterOtp(
        @Valid @RequestBody VerifyOtpRequest request
    ) {
        return ResponseEntity.ok(authService.verifyRegisterOtp(request));
    }

    // user registration
    @PostMapping("/register")
    public ResponseEntity<UserResponse> register(
        @Valid @RequestBody RegisterRequest request
    ) {
        UserResponse response = authService.register(request);
        return ResponseEntity
            .status(HttpStatus.CREATED)
            .body(response);
    }

    // user login
    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(
        @Valid @RequestBody LoginRequest request
    ) {
        AuthResponse response = authService.login(request);

        return ResponseEntity.ok(response);
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<Map<String, String>> forgotPassword(
        @Valid @RequestBody SendOtpRequest request
    ) {
        return ResponseEntity.ok(authService.forgotPassword(request));
    }

    @PostMapping("/reset-password")
    public ResponseEntity<Map<String, String>> resetPassword(
        @Valid @RequestBody ResetPasswordRequest request
    ) {
        return ResponseEntity.ok(authService.resetPassword(request));
    }

    @PostMapping("/google")
    public ResponseEntity<?> googleAuth(
        @Valid @RequestBody GoogleAuthRequest request
    ) {
        AuthService.GoogleAuthResult result = authService.googleAuth(request);

        if (result.created()) {
            return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(result.createdUser());
        }

        return ResponseEntity.ok(result.authResponse());
    }

    // get currently authenticated user
    @GetMapping("/me")
    public ResponseEntity<UserResponse> getCurrentUser(
        Authentication authentication
    ) {
        UserResponse response = authService.getCurrentUser(authentication.getName());

        return ResponseEntity.ok(response);
    }
}
