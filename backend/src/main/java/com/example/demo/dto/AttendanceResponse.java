package com.example.demo.dto;

import java.time.LocalDate;

public class AttendanceResponse {

    private Long id;
    private String employeeName;
    private String employeeEmail;
    private LocalDate date;
    private String checkInTime;
    private String checkOutTime;
    private String status;

    public AttendanceResponse(
        Long id,
        String employeeName,
        String employeeEmail,
        LocalDate date,
        String checkInTime,
        String checkOutTime,
        String status
    ) {
        this.id = id;
        this.employeeName = employeeName;
        this.employeeEmail = employeeEmail;
        this.date = date;
        this.checkInTime = checkInTime;
        this.checkOutTime = checkOutTime;
        this.status = status;
    }

    public Long getId() {
        return id;
    }

    public String getEmployeeName() {
        return employeeName;
    }

    public String getEmployeeEmail() {
        return employeeEmail;
    }

    public LocalDate getDate() {
        return date;
    }

    public String getCheckInTime() {
        return checkInTime;
    }

    public String getCheckOutTime() {
        return checkOutTime;
    }

    public String getStatus() {
        return status;
    }
}
