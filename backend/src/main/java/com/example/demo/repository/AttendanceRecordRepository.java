package com.example.demo.repository;

import com.example.demo.entity.AttendanceRecord;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

public interface AttendanceRecordRepository extends JpaRepository<AttendanceRecord, Long> {

    @EntityGraph(attributePaths = "user")
    Optional<AttendanceRecord> findByUserIdAndWorkDate(Long userId, LocalDate workDate);

    @EntityGraph(attributePaths = "user")
    List<AttendanceRecord> findByUserIdOrderByWorkDateDescCreatedAtDesc(Long userId);

    @EntityGraph(attributePaths = "user")
    List<AttendanceRecord> findAllByOrderByWorkDateDescCreatedAtDesc();
}
