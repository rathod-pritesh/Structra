package com.example.demo.repository;

import com.example.demo.entity.OtpPurpose;
import com.example.demo.entity.OtpVerification;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface OtpVerificationRepository extends JpaRepository<OtpVerification, Long> {

    Optional<OtpVerification> findTopByEmailAndPurposeOrderByCreatedAtDesc(
        String email,
        OtpPurpose purpose
    );
}
