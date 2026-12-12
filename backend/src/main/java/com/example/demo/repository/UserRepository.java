package com.example.demo.repository;

import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {

    Optional<User> findByEmail(String email);

    boolean existsByEmail(String email);

    List<User> findByStatusOrderByCreatedAtAsc(
        UserStatus status
    );

    List<User> findByStatusAndApproverRoleOrderByCreatedAtAsc(
        UserStatus status,
        String approverRole
    );
}
