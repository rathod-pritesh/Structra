package com.example.demo.service;

import com.example.demo.dto.AssignRoleRequest;
import com.example.demo.dto.PendingApprovalResponse;
import com.example.demo.dto.PendingRegistrationResponse;
import com.example.demo.entity.User;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;

@Service
public class ApprovalService {

    private final UserRepository userRepository;

    private static final Set<String> ALLOWED_ROLES = Set.of(
        "SUPERVISOR",
        "ENGINEER",
        "STORE_KEEPER",
        "ACCOUNTS",
        "MANAGER"
    );

    public ApprovalService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    public List<PendingRegistrationResponse> getRoleAssignmentQueue() {

        return userRepository
            .findByStatusOrderByCreatedAtAsc("PENDING_ROLE_ASSIGNMENT")
            .stream()
            .map(user -> new PendingRegistrationResponse(
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getCreatedAt()
            ))
            .toList();
    }

    @Transactional
    public String assignRole(Long userId, AssignRoleRequest request) {

        User user = userRepository.findById(userId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "User not found"
            ));

        if (!"PENDING_ROLE_ASSIGNMENT".equals(user.getStatus())) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "User is not waiting for role assignment"
            );
        }

        String role = request.getRole().trim().toUpperCase();

        if (!ALLOWED_ROLES.contains(role)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Invalid role. ADMIN cannot be assigned through registration."
            );
        }

        user.setRole(role);

        user.setApproverRole(
            "MANAGER".equals(role) ? "ADMIN" : "MANAGER"
        );

        user.setStatus("PENDING_APPROVAL");

        userRepository.save(user);

        return "Role assigned successfully. Waiting for "
            + user.getApproverRole() + " approval.";
    }

    public List<PendingApprovalResponse> getPendingApprovalsForApprover(String approverRole) {

        return userRepository
            .findByStatusAndApproverRoleOrderByCreatedAtAsc("PENDING_APPROVAL", approverRole)
            .stream()
            .map(user -> new PendingApprovalResponse(
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getRole(),
                user.getApproverRole(),
                user.getStatus(),
                user.getCreatedAt()
            ))
            .toList();
    }

    @Transactional
    public String approveUser(Long targetUserId, String approverEmail) {

        User approver = userRepository.findByEmail(approverEmail.trim().toLowerCase())
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Approver account not found"
            ));

        if (!"ACTIVE".equals(approver.getStatus())) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Approver account is not active"
            );
        }

        User targetUser = userRepository.findById(targetUserId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "User not found"
            ));

        if (!"PENDING_APPROVAL".equals(targetUser.getStatus())) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "User is not waiting for approval"
            );
        }

        String requiredApproverRole = targetUser.getApproverRole();
        if (approver.getRole() == null
            || requiredApproverRole == null
            || !requiredApproverRole.equalsIgnoreCase(approver.getRole().trim())) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "You are not authorized to approve this user"
            );
        }

        targetUser.setStatus("ACTIVE");
        targetUser.setApprovedBy(approver.getId());
        targetUser.setApprovedAt(LocalDateTime.now());

        userRepository.save(targetUser);

        return "User approved successfully. Account is now ACTIVE.";
    }
}
