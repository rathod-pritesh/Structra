package com.example.demo.controller;

import com.example.demo.dto.ApplyLeaveRequest;
import com.example.demo.dto.LeaveResponse;
import com.example.demo.service.LeaveService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/leaves")
public class LeaveController {

    private final LeaveService leaveService;

    public LeaveController(LeaveService leaveService) {
        this.leaveService = leaveService;
    }

    @PostMapping
    @PreAuthorize("hasRole('EMPLOYEE')")
    public ResponseEntity<LeaveResponse> applyLeave(
        @Valid @RequestBody ApplyLeaveRequest request,
        Authentication authentication
    ) {
        LeaveResponse response = leaveService.applyLeave(authentication.getName(), request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @GetMapping("/my")
    @PreAuthorize("hasRole('EMPLOYEE')")
    public ResponseEntity<List<LeaveResponse>> getMyLeaves(Authentication authentication) {
        return ResponseEntity.ok(leaveService.getMyLeaves(authentication.getName()));
    }

    @GetMapping
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<List<LeaveResponse>> getAllLeaves(
        @RequestParam(required = false) String status
    ) {
        return ResponseEntity.ok(leaveService.getAllLeaves(status));
    }

    @PatchMapping("/{id}/approve")
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<LeaveResponse> approveLeave(
        @PathVariable Long id,
        Authentication authentication
    ) {
        return ResponseEntity.ok(leaveService.approveLeave(id, authentication.getName()));
    }

    @PatchMapping("/{id}/reject")
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<LeaveResponse> rejectLeave(
        @PathVariable Long id,
        Authentication authentication
    ) {
        return ResponseEntity.ok(leaveService.rejectLeave(id, authentication.getName()));
    }
}
