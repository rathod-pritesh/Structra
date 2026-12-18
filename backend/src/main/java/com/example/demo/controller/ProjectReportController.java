package com.example.demo.controller;

import com.example.demo.dto.ProjectReportResponse;
import com.example.demo.entity.ProjectReport;
import com.example.demo.service.ProjectReportService;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/reports")
public class ProjectReportController {

    private final ProjectReportService reportService;

    public ProjectReportController(ProjectReportService reportService) {
        this.reportService = reportService;
    }

    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<ProjectReportResponse> uploadReport(
        @RequestParam("title") String title,
        @RequestParam(value = "projectId", required = false) Long projectId,
        @RequestParam("file") MultipartFile file,
        Authentication authentication
    ) {
        ProjectReportResponse created = reportService.uploadReport(
            title,
            projectId,
            file,
            authentication.getName()
        );
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('ADMIN', 'SITE_MANAGER')")
    public ResponseEntity<List<ProjectReportResponse>> getReports(
        @RequestParam(required = false) Long projectId
    ) {
        return ResponseEntity.ok(reportService.getReports(projectId));
    }

    @GetMapping("/{id}/download")
    @PreAuthorize("hasAnyRole('ADMIN', 'SITE_MANAGER')")
    public ResponseEntity<byte[]> downloadReport(@PathVariable Long id) {
        ProjectReport report = reportService.getReportForDownload(id);
        return ResponseEntity.ok()
            .contentType(MediaType.parseMediaType(report.getContentType()))
            .header(
                HttpHeaders.CONTENT_DISPOSITION,
                "inline; filename=\"" + report.getFileName().replace("\"", "") + "\""
            )
            .body(report.getFileData());
    }
}
