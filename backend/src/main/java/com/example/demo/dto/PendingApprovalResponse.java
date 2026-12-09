package com.example.demo.dto;

import java.time.LocalDateTime;

public class PendingApprovalResponse {

    private Long id;
    private String name;
    private String email;
    private String role;
    private String approverRole;
    private String status;
    private LocalDateTime createdAt;

    public PendingApprovalResponse(
        Long id,
        String name,
        String email,
        String role,
        String approverRole,
        String status,
        LocalDateTime createdAt
    ) {
        this.id = id;
        this.name = name;
        this.email = email;
        this.role = role;
        this.approverRole = approverRole;
        this.status = status;
        this.createdAt = createdAt;
    }

    public Long getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public String getEmail() {
        return email;
    }

    public String getRole() {
        return role;
    }

    public String getApproverRole() {
        return approverRole;
    }

    public String getStatus() {
        return status;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }
}
