package com.example.demo.controller;

import com.example.demo.dto.AssignRoleRequest;
import com.example.demo.dto.PendingApprovalResponse;
import com.example.demo.dto.PendingRegistrationResponse;
import com.example.demo.service.ApprovalService;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/approvals")
public class ApprovalController {

    private final ApprovalService approvalService;

    public ApprovalController(ApprovalService approvalService) {
        this.approvalService = approvalService;
    }

    @GetMapping("/role-assignment-queue")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<List<PendingRegistrationResponse>>
    getRoleAssignmentQueue() {

        return ResponseEntity.ok(
            approvalService.getRoleAssignmentQueue()
        );
    }

    @PatchMapping("/users/{id}/assign-role")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<Map<String, String>> assignRole(
        @PathVariable Long id,
        @Valid @RequestBody AssignRoleRequest request,
        Authentication authentication
    ) {

        String message = approvalService.assignRole(id, request, authentication.getName());

        return ResponseEntity.ok(Map.of("message", message));
    }

    @GetMapping("/pending/admin")
    @PreAuthorize("hasRole('ADMIN')")
    public ResponseEntity<List<PendingApprovalResponse>> getAdminApprovalQueue() {

        return ResponseEntity.ok(
            approvalService.getPendingApprovalsForApprover("ADMIN")
        );
    }

    @GetMapping("/pending/manager")
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<List<PendingApprovalResponse>> getManagerApprovalQueue() {

        return ResponseEntity.ok(
            approvalService.getPendingApprovalsForApprover("SITE_MANAGER")
        );
    }

    @PatchMapping("/users/{id}/approve")
    @PreAuthorize("hasAnyRole('ADMIN', 'SITE_MANAGER')")
    public ResponseEntity<Map<String, String>> approveUser(
        @PathVariable Long id,
        Authentication authentication
    ) {

        String message = approvalService.approveUser(id, authentication.getName());

        return ResponseEntity.ok(Map.of("message", message));
    }

    @PatchMapping("/users/{id}/decline")
    @PreAuthorize("hasAnyRole('ADMIN', 'SITE_MANAGER')")
    public ResponseEntity<Map<String, String>> declineUser(
        @PathVariable Long id,
        Authentication authentication
    ) {

        String message = approvalService.declineUser(id, authentication.getName());

        return ResponseEntity.ok(Map.of("message", message));
    }
}
