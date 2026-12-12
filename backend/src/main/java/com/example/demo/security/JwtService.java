package com.example.demo.security;

import com.example.demo.entity.User;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Keys;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.util.Date;

@Service
public class JwtService {

    private final SecretKey secretKey;
    private final long expirationMs;

    public JwtService(
            @Value("${jwt.secret}") String secret,
            @Value("${jwt.expiration-ms}") long expirationMs) {

        this.secretKey = Keys.hmacShaKeyFor(
                Decoders.BASE64.decode(secret)
        );

        this.expirationMs = expirationMs;
    }

    // generate JWT token with user claims
    public String generateToken(User user) {

        Date now = new Date();
        Date expiration = new Date(
                now.getTime() + expirationMs
        );

        return Jwts.builder()
                .subject(user.getEmail())
                .claim("userId", user.getId())
                .claim("email", user.getEmail())
                .claim("name", user.getName())
                .claim("role", user.getRole() != null ? user.getRole().name() : null)
                .issuedAt(now)
                .expiration(expiration)
                .signWith(secretKey)
                .compact();
    }

    // generate short-lived verification token after OTP verification
    public String generateVerificationToken(String email, String purpose) {

        Date now = new Date();
        Date expiration = new Date(now.getTime() + 15 * 60 * 1000L);

        return Jwts.builder()
                .subject(email)
                .claim("purpose", purpose)
                .claim("type", "OTP_VERIFICATION")
                .issuedAt(now)
                .expiration(expiration)
                .signWith(secretKey)
                .compact();
    }

    // validate verification token matches expected email and purpose
    public boolean isVerificationTokenValid(String token, String email, String expectedPurpose) {
        try {
            Claims claims = extractAllClaims(token);
            return "OTP_VERIFICATION".equals(claims.get("type", String.class))
                && expectedPurpose.equals(claims.get("purpose", String.class))
                && email.equalsIgnoreCase(claims.getSubject())
                && claims.getExpiration().after(new Date());
        } catch (Exception ex) {
            return false;
        }
    }

    // extract email from token
    public String extractEmail(String token) {

        return extractAllClaims(token).getSubject();
    }

    // validate and extract token claims
    public Claims extractAllClaims(String token) {

        return Jwts.parser()
                .verifyWith(secretKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }
}