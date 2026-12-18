package com.example.demo.service;

import com.example.demo.dto.ProjectReportResponse;
import com.example.demo.entity.Project;
import com.example.demo.entity.ProjectReport;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.repository.ProjectReportRepository;
import com.example.demo.repository.ProjectRepository;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.List;
import java.util.Locale;

@Service
public class ProjectReportService {

    private final ProjectReportRepository reportRepository;
    private final ProjectRepository projectRepository;
    private final UserRepository userRepository;

    public ProjectReportService(
        ProjectReportRepository reportRepository,
        ProjectRepository projectRepository,
        UserRepository userRepository
    ) {
        this.reportRepository = reportRepository;
        this.projectRepository = projectRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public ProjectReportResponse uploadReport(
        String title,
        Long projectId,
        MultipartFile file,
        String userEmail
    ) {
        User manager = findActiveUser(userEmail);

        if (title == null || title.isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Report title is required"
            );
        }

        if (file == null || file.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Report file (PDF or DOC/DOCX) is required"
            );
        }

        String originalName = file.getOriginalFilename() != null
            ? file.getOriginalFilename().trim()
            : "report.pdf";
        String fileType = resolveAllowedFileType(originalName);

        Project project = null;
        if (projectId != null) {
            project = projectRepository.findById(projectId)
                .orElseThrow(() -> new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Project not found"
                ));
        }

        byte[] bytes;
        try {
            bytes = file.getBytes();
        } catch (IOException ex) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Failed to read uploaded file"
            );
        }

        String contentType = file.getContentType() != null && !file.getContentType().isBlank()
            ? file.getContentType()
            : defaultContentType(fileType);

        ProjectReport report = new ProjectReport();
        report.setProject(project);
        report.setTitle(title.trim());
        report.setFileName(originalName);
        report.setFileType(fileType);
        report.setContentType(contentType);
        report.setFileSize(file.getSize());
        report.setFileData(bytes);
        report.setUploadedBy(manager);

        ProjectReport saved = reportRepository.save(report);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public List<ProjectReportResponse> getReports(Long projectId) {
        List<ProjectReport> reports = projectId != null
            ? reportRepository.findByProjectIdOrderByCreatedAtDescIdDesc(projectId)
            : reportRepository.findAllByOrderByCreatedAtDescIdDesc();

        return reports.stream().map(this::toResponse).toList();
    }

    @Transactional(readOnly = true)
    public ProjectReport getReportForDownload(Long id) {
        return reportRepository.findById(id)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Report not found"
            ));
    }

    private String resolveAllowedFileType(String fileName) {
        String lower = fileName.toLowerCase(Locale.ROOT);
        if (lower.endsWith(".pdf")) {
            return "PDF";
        }
        if (lower.endsWith(".doc")) {
            return "DOC";
        }
        if (lower.endsWith(".docx")) {
            return "DOCX";
        }
        throw new ResponseStatusException(
            HttpStatus.BAD_REQUEST,
            "Only PDF, DOC, or DOCX files are allowed"
        );
    }

    private String defaultContentType(String fileType) {
        return switch (fileType) {
            case "PDF" -> "application/pdf";
            case "DOC" -> "application/msword";
            case "DOCX" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
            default -> "application/octet-stream";
        };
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

    private ProjectReportResponse toResponse(ProjectReport report) {
        return new ProjectReportResponse(
            report.getId(),
            report.getProject() != null ? report.getProject().getId() : null,
            report.getProject() != null ? report.getProject().getName() : null,
            report.getTitle(),
            report.getFileName(),
            report.getFileType(),
            report.getFileSize(),
            report.getUploadedBy().getId(),
            report.getUploadedBy().getName(),
            report.getCreatedAt()
        );
    }
}
