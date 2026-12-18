package com.example.demo.service;

import com.example.demo.dto.CreateProjectRequest;
import com.example.demo.dto.InventoryLogResponse;
import com.example.demo.dto.ProjectInventorySummaryResponse;
import com.example.demo.dto.ProjectResponse;
import com.example.demo.dto.UpdateProjectRequest;
import com.example.demo.entity.InventoryItem;
import com.example.demo.entity.InventoryLog;
import com.example.demo.entity.Project;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.repository.InventoryLogRepository;
import com.example.demo.repository.ProjectRepository;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class ProjectService {

    private final ProjectRepository projectRepository;
    private final InventoryLogRepository inventoryLogRepository;
    private final InventoryService inventoryService;
    private final UserRepository userRepository;

    public ProjectService(
        ProjectRepository projectRepository,
        InventoryLogRepository inventoryLogRepository,
        InventoryService inventoryService,
        UserRepository userRepository
    ) {
        this.projectRepository = projectRepository;
        this.inventoryLogRepository = inventoryLogRepository;
        this.inventoryService = inventoryService;
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public List<ProjectResponse> getAllProjects() {
        return projectRepository
            .findAllByOrderByUpdatedAtDescIdDesc()
            .stream()
            .map(this::toResponse)
            .toList();
    }

    @Transactional
    public ProjectResponse createProject(CreateProjectRequest request, String userEmail) {
        User creator = findActiveUser(userEmail);

        Project project = new Project();
        project.setName(request.getName().trim());
        project.setLocation(request.getLocation().trim());
        project.setProgress(request.getProgress() != null ? request.getProgress() : 5);
        project.setStatus(
            request.getStatus() != null && !request.getStatus().isBlank()
                ? request.getStatus().trim()
                : "In Progress"
        );
        project.setDeadline(
            request.getDeadline() != null && !request.getDeadline().isBlank()
                ? request.getDeadline().trim()
                : "TBD"
        );
        project.setCreatedBy(creator);

        Project saved = projectRepository.save(project);
        return toResponse(saved);
    }

    @Transactional
    public ProjectResponse updateProject(Long id, UpdateProjectRequest request) {
        Project project = projectRepository.findById(id)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Project not found"
            ));

        if (request.getProgress() != null) {
            project.setProgress(request.getProgress());
        }
        if (request.getStatus() != null && !request.getStatus().isBlank()) {
            project.setStatus(request.getStatus().trim());
        }
        if (request.getDeadline() != null && !request.getDeadline().isBlank()) {
            project.setDeadline(request.getDeadline().trim());
        }
        if (request.getLocation() != null && !request.getLocation().isBlank()) {
            project.setLocation(request.getLocation().trim());
        }

        Project saved = projectRepository.save(project);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public ProjectInventorySummaryResponse getProjectInventorySummary(Long projectId) {
        Project project = projectRepository.findById(projectId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Project not found"
            ));

        List<InventoryLog> logs = inventoryLogRepository.findByProjectIdOrderByCreatedAtDescIdDesc(projectId);
        Map<Long, ProjectInventorySummaryResponse.MaterialUsageItem> byMaterial = new LinkedHashMap<>();

        for (InventoryLog log : logs) {
            InventoryItem material = log.getMaterial();
            Long matId = material.getId();

            byMaterial.compute(matId, (k, existing) -> {
                if (existing == null) {
                    return new ProjectInventorySummaryResponse.MaterialUsageItem(
                        matId,
                        log.getMaterialName(),
                        material.getSku(),
                        material.getCategory(),
                        log.getUnit(),
                        log.getQuantity()
                    );
                }
                return new ProjectInventorySummaryResponse.MaterialUsageItem(
                    existing.materialId(),
                    existing.materialName(),
                    existing.sku(),
                    existing.category(),
                    existing.unit(),
                    existing.totalQuantityUsed().add(log.getQuantity())
                );
            });
        }

        List<InventoryLogResponse> recentLogs = logs.stream()
            .map(inventoryService::toLogResponse)
            .toList();

        return new ProjectInventorySummaryResponse(
            project.getId(),
            project.getName(),
            List.copyOf(byMaterial.values()),
            recentLogs
        );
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

    private ProjectResponse toResponse(Project project) {
        return new ProjectResponse(
            project.getId(),
            project.getName(),
            project.getLocation(),
            project.getProgress(),
            project.getStatus(),
            project.getDeadline(),
            project.getCreatedBy() != null ? project.getCreatedBy().getId() : null,
            project.getCreatedAt(),
            project.getUpdatedAt()
        );
    }
}
