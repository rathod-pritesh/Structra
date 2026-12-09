package com.example.demo.controller;

import com.example.demo.dto.*;
import com.example.demo.service.*;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController 
@RequestMapping("/auth")
public class AuthController {
    
    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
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

    // get currently authenticated user
    @GetMapping("/me")
    public ResponseEntity<UserResponse> getCurrentUser(
        Authentication authentication
    ) {
        UserResponse response = authService.getCurrentUser(authentication.getName());

        return ResponseEntity.ok(response);
    }
}
