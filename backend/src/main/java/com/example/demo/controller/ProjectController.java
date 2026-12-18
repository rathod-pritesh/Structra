package com.example.demo.controller;

import com.example.demo.dto.CreateProjectRequest;
import com.example.demo.dto.ProjectInventorySummaryResponse;
import com.example.demo.dto.ProjectResponse;
import com.example.demo.dto.UpdateProjectRequest;
import com.example.demo.service.ProjectService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/projects")
public class ProjectController {

    private final ProjectService projectService;

    public ProjectController(ProjectService projectService) {
        this.projectService = projectService;
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('SITE_MANAGER', 'ADMIN')")
    public ResponseEntity<List<ProjectResponse>> getAllProjects() {
        return ResponseEntity.ok(projectService.getAllProjects());
    }

    @PostMapping
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<ProjectResponse> createProject(
        @Valid @RequestBody CreateProjectRequest request,
        Authentication authentication
    ) {
        ProjectResponse created = projectService.createProject(request, authentication.getName());
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @PatchMapping("/{id}")
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<ProjectResponse> updateProject(
        @PathVariable Long id,
        @Valid @RequestBody UpdateProjectRequest request
    ) {
        return ResponseEntity.ok(projectService.updateProject(id, request));
    }

    @GetMapping("/{id}/inventory")
    @PreAuthorize("hasAnyRole('SITE_MANAGER', 'ADMIN')")
    public ResponseEntity<ProjectInventorySummaryResponse> getProjectInventorySummary(
        @PathVariable Long id
    ) {
        return ResponseEntity.ok(projectService.getProjectInventorySummary(id));
    }
}
