package com.example.demo.dto;

import java.time.LocalDateTime;

public class ProjectReportResponse {

    private Long id;
    private Long projectId;
    private String projectName;
    private String title;
    private String fileName;
    private String fileType;
    private long fileSize;
    private Long uploadedBy;
    private String uploadedByName;
    private LocalDateTime createdAt;

    public ProjectReportResponse(
        Long id,
        Long projectId,
        String projectName,
        String title,
        String fileName,
        String fileType,
        long fileSize,
        Long uploadedBy,
        String uploadedByName,
        LocalDateTime createdAt
    ) {
        this.id = id;
        this.projectId = projectId;
        this.projectName = projectName;
        this.title = title;
        this.fileName = fileName;
        this.fileType = fileType;
        this.fileSize = fileSize;
        this.uploadedBy = uploadedBy;
        this.uploadedByName = uploadedByName;
        this.createdAt = createdAt;
    }

    public Long getId() {
        return id;
    }

    public Long getProjectId() {
        return projectId;
    }

    public String getProjectName() {
        return projectName;
    }

    public String getTitle() {
        return title;
    }

    public String getFileName() {
        return fileName;
    }

    public String getFileType() {
        return fileType;
    }

    public long getFileSize() {
        return fileSize;
    }

    public Long getUploadedBy() {
        return uploadedBy;
    }

    public String getUploadedByName() {
        return uploadedByName;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }
}
