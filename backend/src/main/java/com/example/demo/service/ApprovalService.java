package com.example.demo.service;

import com.example.demo.dto.AssignRoleRequest;
import com.example.demo.dto.PendingApprovalResponse;
import com.example.demo.dto.PendingRegistrationResponse;
import com.example.demo.entity.Role;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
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

    private static final Set<Role> ASSIGNABLE_ROLES = Set.of(
        Role.SITE_MANAGER,
        Role.EMPLOYEE
    );

    public ApprovalService(UserRepository userRepository) {
        this.userRepository = userRepository;
    }

    public List<PendingRegistrationResponse> getRoleAssignmentQueue() {

        return userRepository
            .findByStatusOrderByCreatedAtAsc(UserStatus.PENDING_ROLE_ASSIGNMENT)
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
    public String assignRole(Long userId, AssignRoleRequest request, String adminEmail) {

        User admin = findActiveApprover(adminEmail);

        User user = userRepository.findById(userId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "User not found"
            ));

        if (user.getStatus() != UserStatus.PENDING_ROLE_ASSIGNMENT) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "User is not waiting for role assignment"
            );
        }

        boolean shouldApprove = request.getApprove() == null || request.getApprove();

        if (!shouldApprove) {
            user.setStatus(UserStatus.DECLINED);
            userRepository.save(user);
            return "User request declined.";
        }

        if (request.getRole() == null || request.getRole().isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Role is required when approving"
            );
        }

        Role role = parseAssignableRole(request.getRole());

        user.setRole(role);

        if (role == Role.SITE_MANAGER) {
            user.setApproverRole("ADMIN");
            user.setStatus(UserStatus.ACTIVE);
            user.setApprovedBy(admin.getId());
            user.setApprovedAt(LocalDateTime.now());
            userRepository.save(user);
            return "Site Manager role assigned and account activated.";
        }

        user.setApproverRole("SITE_MANAGER");
        user.setStatus(UserStatus.PENDING_APPROVAL);
        userRepository.save(user);

        return "Role assigned successfully. Waiting for SITE_MANAGER approval.";
    }

    public List<PendingApprovalResponse> getPendingApprovalsForApprover(String approverRole) {

        return userRepository
            .findByStatusAndApproverRoleOrderByCreatedAtAsc(UserStatus.PENDING_APPROVAL, approverRole)
            .stream()
            .map(user -> new PendingApprovalResponse(
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getRole() != null ? user.getRole().name() : null,
                user.getApproverRole(),
                user.getStatus().name(),
                user.getCreatedAt()
            ))
            .toList();
    }

    @Transactional
    public String approveUser(Long targetUserId, String approverEmail) {

        User approver = findActiveApprover(approverEmail);
        User targetUser = findPendingApprovalTarget(targetUserId, approver);

        targetUser.setStatus(UserStatus.ACTIVE);
        targetUser.setApprovedBy(approver.getId());
        targetUser.setApprovedAt(LocalDateTime.now());

        userRepository.save(targetUser);

        return "User approved successfully. Account is now ACTIVE.";
    }

    @Transactional
    public String declineUser(Long targetUserId, String approverEmail) {

        User approver = findActiveApprover(approverEmail);
        User targetUser = findPendingApprovalTarget(targetUserId, approver);

        targetUser.setStatus(UserStatus.DECLINED);
        userRepository.save(targetUser);

        return "User request declined.";
    }

    private Role parseAssignableRole(String rawRole) {
        try {
            Role role = Role.valueOf(rawRole.trim().toUpperCase());
            if (!ASSIGNABLE_ROLES.contains(role)) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid role. Only SITE_MANAGER or EMPLOYEE can be assigned."
                );
            }
            return role;
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Invalid role. Only SITE_MANAGER or EMPLOYEE can be assigned."
            );
        }
    }

    private User findActiveApprover(String approverEmail) {
        User approver = userRepository.findByEmail(approverEmail.trim().toLowerCase())
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Approver account not found"
            ));

        if (approver.getStatus() != UserStatus.ACTIVE) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Approver account is not active"
            );
        }
        return approver;
    }

    private User findPendingApprovalTarget(Long targetUserId, User approver) {
        User targetUser = userRepository.findById(targetUserId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "User not found"
            ));

        if (targetUser.getStatus() != UserStatus.PENDING_APPROVAL) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "User is not waiting for approval"
            );
        }

        String requiredApproverRole = targetUser.getApproverRole();
        if (approver.getRole() == null
            || requiredApproverRole == null
            || !requiredApproverRole.equalsIgnoreCase(approver.getRole().name())) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "You are not authorized to act on this user"
            );
        }
        return targetUser;
    }
}
