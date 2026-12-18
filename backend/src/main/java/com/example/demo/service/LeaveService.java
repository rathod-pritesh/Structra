package com.example.demo.service;

import com.example.demo.dto.ApplyLeaveRequest;
import com.example.demo.dto.LeaveResponse;
import com.example.demo.entity.LeaveRequest;
import com.example.demo.entity.LeaveStatus;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.repository.LeaveRequestRepository;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class LeaveService {

    private final LeaveRequestRepository leaveRepository;
    private final UserRepository userRepository;

    public LeaveService(
        LeaveRequestRepository leaveRepository,
        UserRepository userRepository
    ) {
        this.leaveRepository = leaveRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public LeaveResponse applyLeave(String email, ApplyLeaveRequest request) {
        User employee = findActiveUser(email);

        if (request.getToDate().isBefore(request.getFromDate())) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "toDate must be on or after fromDate"
            );
        }

        LeaveRequest leave = new LeaveRequest();
        leave.setUser(employee);
        leave.setLeaveType(request.getLeaveType().trim());
        leave.setFromDate(request.getFromDate());
        leave.setToDate(request.getToDate());
        leave.setReason(request.getReason().trim());
        leave.setStatus(LeaveStatus.PENDING);

        LeaveRequest saved = leaveRepository.save(leave);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public List<LeaveResponse> getMyLeaves(String email) {
        User employee = findActiveUser(email);
        return leaveRepository
            .findByUserIdOrderByCreatedAtDesc(employee.getId())
            .stream()
            .map(this::toResponse)
            .toList();
    }

    @Transactional(readOnly = true)
    public List<LeaveResponse> getAllLeaves(String statusFilter) {
        List<LeaveRequest> leaves;
        if (statusFilter != null && !statusFilter.isBlank()) {
            LeaveStatus status = parseStatus(statusFilter);
            leaves = leaveRepository.findByStatusOrderByCreatedAtDesc(status);
        } else {
            leaves = leaveRepository.findAllByOrderByCreatedAtDesc();
        }
        return leaves.stream().map(this::toResponse).toList();
    }

    @Transactional
    public LeaveResponse approveLeave(Long leaveId, String reviewerEmail) {
        return reviewLeave(leaveId, reviewerEmail, LeaveStatus.APPROVED);
    }

    @Transactional
    public LeaveResponse rejectLeave(Long leaveId, String reviewerEmail) {
        return reviewLeave(leaveId, reviewerEmail, LeaveStatus.REJECTED);
    }

    private LeaveResponse reviewLeave(Long leaveId, String reviewerEmail, LeaveStatus targetStatus) {
        User reviewer = findActiveUser(reviewerEmail);

        LeaveRequest leave = leaveRepository.findById(leaveId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Leave request not found"
            ));

        if (leave.getStatus() != LeaveStatus.PENDING) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Leave request has already been reviewed"
            );
        }

        leave.setStatus(targetStatus);
        leave.setReviewedBy(reviewer.getId());
        leave.setReviewedAt(LocalDateTime.now());

        LeaveRequest saved = leaveRepository.save(leave);
        return toResponse(saved);
    }

    private LeaveStatus parseStatus(String rawStatus) {
        try {
            return LeaveStatus.valueOf(rawStatus.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Invalid leave status. Allowed values: PENDING, APPROVED, REJECTED"
            );
        }
    }

    private User findActiveUser(String email) {
        User user = userRepository.findByEmail(email.trim().toLowerCase())
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "User not found"
            ));

        if (user.getStatus() != UserStatus.ACTIVE) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "User account is not active"
            );
        }
        return user;
    }

    private LeaveResponse toResponse(LeaveRequest leave) {
        return new LeaveResponse(
            leave.getId(),
            leave.getUser().getName(),
            leave.getUser().getEmail(),
            leave.getLeaveType(),
            leave.getFromDate(),
            leave.getToDate(),
            leave.getReason(),
            leave.getStatus().name(),
            leave.getCreatedAt(),
            leave.getReviewedBy(),
            leave.getReviewedAt()
        );
    }
}
