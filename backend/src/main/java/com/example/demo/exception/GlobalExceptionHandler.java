package com.example.demo.exception;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.util.Map;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(AccountStatusException.class)
    public ResponseEntity<Map<String, String>> handleAccountStatusException(AccountStatusException ex) {
        return ResponseEntity
            .status(ex.getStatus())
            .body(Map.of(
                "code", ex.getCode(),
                "message", ex.getMessage()
            ));
    }
}
