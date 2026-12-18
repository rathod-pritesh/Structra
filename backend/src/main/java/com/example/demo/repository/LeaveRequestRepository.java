package com.example.demo.repository;

import com.example.demo.entity.LeaveRequest;
import com.example.demo.entity.LeaveStatus;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface LeaveRequestRepository extends JpaRepository<LeaveRequest, Long> {

    @EntityGraph(attributePaths = "user")
    List<LeaveRequest> findByUserIdOrderByCreatedAtDesc(Long userId);

    @EntityGraph(attributePaths = "user")
    List<LeaveRequest> findAllByOrderByCreatedAtDesc();

    @EntityGraph(attributePaths = "user")
    List<LeaveRequest> findByStatusOrderByCreatedAtDesc(LeaveStatus status);
}
