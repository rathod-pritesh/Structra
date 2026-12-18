package com.example.demo.service;

import com.example.demo.dto.AttendanceResponse;
import com.example.demo.entity.AttendanceRecord;
import com.example.demo.entity.AttendanceStatus;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.repository.AttendanceRecordRepository;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

@Service
public class AttendanceService {

    private static final DateTimeFormatter TIME_FORMATTER = DateTimeFormatter.ofPattern("HH:mm:ss");

    private final AttendanceRecordRepository attendanceRepository;
    private final UserRepository userRepository;

    public AttendanceService(
        AttendanceRecordRepository attendanceRepository,
        UserRepository userRepository
    ) {
        this.attendanceRepository = attendanceRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public AttendanceResponse checkIn(String email) {
        User employee = findActiveUser(email);
        LocalDate today = LocalDate.now();

        if (attendanceRepository.findByUserIdAndWorkDate(employee.getId(), today).isPresent()) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Already checked in today"
            );
        }

        AttendanceRecord record = new AttendanceRecord();
        record.setUser(employee);
        record.setWorkDate(today);
        record.setCheckInTime(LocalTime.now());
        record.setStatus(AttendanceStatus.PRESENT);

        AttendanceRecord saved = attendanceRepository.save(record);
        return toResponse(saved);
    }

    @Transactional
    public AttendanceResponse checkOut(String email) {
        User employee = findActiveUser(email);
        LocalDate today = LocalDate.now();

        AttendanceRecord record = attendanceRepository
            .findByUserIdAndWorkDate(employee.getId(), today)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "No check-in record found for today"
            ));

        if (record.getCheckOutTime() != null) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Already checked out today"
            );
        }

        record.setCheckOutTime(LocalTime.now());
        AttendanceRecord saved = attendanceRepository.save(record);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public List<AttendanceResponse> getMyAttendance(String email) {
        User employee = findActiveUser(email);
        return attendanceRepository
            .findByUserIdOrderByWorkDateDescCreatedAtDesc(employee.getId())
            .stream()
            .map(this::toResponse)
            .toList();
    }

    @Transactional(readOnly = true)
    public List<AttendanceResponse> getAllAttendance() {
        return attendanceRepository
            .findAllByOrderByWorkDateDescCreatedAtDesc()
            .stream()
            .map(this::toResponse)
            .toList();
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

    private AttendanceResponse toResponse(AttendanceRecord record) {
        return new AttendanceResponse(
            record.getId(),
            record.getUser().getName(),
            record.getUser().getEmail(),
            record.getWorkDate(),
            record.getCheckInTime() != null ? record.getCheckInTime().format(TIME_FORMATTER) : null,
            record.getCheckOutTime() != null ? record.getCheckOutTime().format(TIME_FORMATTER) : null,
            record.getStatus().name()
        );
    }
}
