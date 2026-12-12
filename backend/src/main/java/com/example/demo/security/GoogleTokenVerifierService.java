package com.example.demo.security;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

@Service
public class GoogleTokenVerifierService {

    private final HttpClient httpClient;
    private final JsonMapper jsonMapper;
    private final String googleClientId;

    public GoogleTokenVerifierService(
        @Value("${google.client-id:}") String googleClientId
    ) {
        this.httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .build();
        this.jsonMapper = JsonMapper.builder().build();
        this.googleClientId = googleClientId;
    }

    public GoogleUserInfo verify(String idToken) {
        try {
            String encodedToken = URLEncoder.encode(idToken.trim(), StandardCharsets.UTF_8);
            HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create("https://oauth2.googleapis.com/tokeninfo?id_token=" + encodedToken))
                .timeout(Duration.ofSeconds(5))
                .GET()
                .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());

            if (response.statusCode() != 200) {
                throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Invalid Google ID token"
                );
            }

            JsonNode payload = jsonMapper.readTree(response.body());

            if (googleClientId != null && !googleClientId.isBlank()) {
                String aud = payload.path("aud").asString("");
                if (!googleClientId.equals(aud)) {
                    throw new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED,
                        "Google token audience mismatch"
                    );
                }
            }

            boolean emailVerified = "true".equalsIgnoreCase(payload.path("email_verified").asString(""));
            String email = payload.path("email").asString("").trim().toLowerCase();
            String name = payload.path("name").asString("").trim();

            if (!emailVerified || email.isBlank()) {
                throw new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Google account email is not verified"
                );
            }

            if (name.isBlank()) {
                name = email.substring(0, email.indexOf('@'));
            }

            return new GoogleUserInfo(email, name);
        } catch (ResponseStatusException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Failed to verify Google ID token"
            );
        }
    }

    public record GoogleUserInfo(String email, String name) {
    }
}
