package com.example.demo.service;

import com.example.demo.dto.*;
import com.example.demo.entity.InventoryItem;
import com.example.demo.entity.InventoryLog;
import com.example.demo.entity.Project;
import com.example.demo.entity.User;
import com.example.demo.entity.UserStatus;
import com.example.demo.repository.InventoryItemRepository;
import com.example.demo.repository.InventoryLogRepository;
import com.example.demo.repository.ProjectRepository;
import com.example.demo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class InventoryService {

    private final InventoryItemRepository itemRepository;
    private final InventoryLogRepository logRepository;
    private final ProjectRepository projectRepository;
    private final UserRepository userRepository;

    public InventoryService(
        InventoryItemRepository itemRepository,
        InventoryLogRepository logRepository,
        ProjectRepository projectRepository,
        UserRepository userRepository
    ) {
        this.itemRepository = itemRepository;
        this.logRepository = logRepository;
        this.projectRepository = projectRepository;
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public List<InventoryItemResponse> getAllItems() {
        return itemRepository
            .findAllByOrderByUpdatedAtDescIdDesc()
            .stream()
            .map(this::toItemResponse)
            .toList();
    }

    @Transactional
    public InventoryItemResponse createItem(CreateInventoryItemRequest request, String userEmail) {
        User creator = findActiveUser(userEmail);

        if (request.getStock() == null || request.getStock().compareTo(BigDecimal.ZERO) <= 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Stock must be greater than 0"
            );
        }

        BigDecimal minBuffer = request.getMinBuffer() != null ? request.getMinBuffer() : BigDecimal.TEN;
        if (minBuffer.compareTo(BigDecimal.ZERO) < 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "minBuffer cannot be negative"
            );
        }

        String sku = request.getSku().trim().toUpperCase();
        if (itemRepository.existsBySkuIgnoreCase(sku)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "SKU already exists"
            );
        }

        InventoryItem item = new InventoryItem();
        item.setName(request.getName().trim());
        item.setSku(sku);
        item.setCategory(request.getCategory().trim());
        item.setStock(request.getStock());
        item.setUnit(request.getUnit().trim());
        item.setMinBuffer(minBuffer);
        item.setLocation(request.getLocation().trim());
        item.setCreatedBy(creator);

        InventoryItem saved = itemRepository.save(item);
        return toItemResponse(saved);
    }

    @Transactional
    public DeductInventoryResponse deductStock(Long itemId, DeductInventoryRequest request, String userEmail) {
        User logger = findActiveUser(userEmail);

        if (request.getQuantity() == null || request.getQuantity().compareTo(BigDecimal.ZERO) <= 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Quantity must be greater than 0"
            );
        }

        Project linkedProject = resolveProject(request);

        InventoryItem item = itemRepository.findById(itemId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Inventory item not found"
            ));

        if (request.getQuantity().compareTo(item.getStock()) > 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Insufficient stock. Available: " + item.getStock() + " " + item.getUnit()
            );
        }

        item.setStock(item.getStock().subtract(request.getQuantity()));
        InventoryItem updatedItem = itemRepository.save(item);

        InventoryLog log = new InventoryLog();
        log.setMaterial(updatedItem);
        log.setMaterialName(updatedItem.getName());
        log.setQuantity(request.getQuantity());
        log.setUnit(updatedItem.getUnit());
        log.setProject(linkedProject);
        log.setProjectName(linkedProject != null ? linkedProject.getName() : request.getProject().trim());
        log.setPurpose(request.getPurpose().trim());
        log.setLoggedBy(logger);

        InventoryLog savedLog = logRepository.save(log);

        return new DeductInventoryResponse(toItemResponse(updatedItem), toLogResponse(savedLog));
    }

    @Transactional(readOnly = true)
    public List<InventoryLogResponse> getLogs(Long projectId, Long materialId) {
        List<InventoryLog> logs;
        if (projectId != null) {
            logs = logRepository.findByProjectIdOrderByCreatedAtDescIdDesc(projectId);
        } else if (materialId != null) {
            logs = logRepository.findByMaterialIdOrderByCreatedAtDescIdDesc(materialId);
        } else {
            logs = logRepository.findAllByOrderByCreatedAtDescIdDesc();
        }
        return logs.stream().map(this::toLogResponse).toList();
    }

    @Transactional(readOnly = true)
    public List<MaterialProjectUsageResponse> getProjectUsageByMaterial(Long materialId) {
        InventoryItem item = itemRepository.findById(materialId)
            .orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Inventory item not found"
            ));

        List<InventoryLog> logs = logRepository.findByMaterialIdOrderByCreatedAtDescIdDesc(materialId);
        Map<String, MaterialProjectUsageResponse> grouped = new LinkedHashMap<>();

        for (InventoryLog log : logs) {
            Long projId = log.getProject() != null ? log.getProject().getId() : null;
            String projName = log.getProject() != null ? log.getProject().getName() : log.getProjectName();
            String key = (projId != null ? "ID:" + projId : "NAME:" + projName.toLowerCase());

            grouped.compute(key, (k, existing) -> {
                if (existing == null) {
                    return new MaterialProjectUsageResponse(projId, projName, log.getQuantity(), item.getUnit());
                }
                return new MaterialProjectUsageResponse(
                    existing.getProjectId(),
                    existing.getProjectName(),
                    existing.getTotalQuantity().add(log.getQuantity()),
                    existing.getUnit()
                );
            });
        }

        return List.copyOf(grouped.values());
    }

    private Project resolveProject(DeductInventoryRequest request) {
        if (request.getProjectId() != null) {
            return projectRepository.findById(request.getProjectId())
                .orElseThrow(() -> new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Project not found"
                ));
        }

        if (request.getProject() == null || request.getProject().isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Either projectId or project name is required"
            );
        }

        return projectRepository
            .findFirstByNameIgnoreCase(request.getProject().trim())
            .orElse(null);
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

    private InventoryItemResponse toItemResponse(InventoryItem item) {
        return new InventoryItemResponse(
            item.getId(),
            item.getName(),
            item.getSku(),
            item.getCategory(),
            item.getStock(),
            item.getUnit(),
            item.getMinBuffer(),
            item.getLocation(),
            item.getCreatedBy() != null ? item.getCreatedBy().getId() : null,
            item.getUpdatedAt()
        );
    }

    public InventoryLogResponse toLogResponse(InventoryLog log) {
        return new InventoryLogResponse(
            log.getId(),
            log.getMaterial().getId(),
            log.getMaterialName(),
            log.getQuantity(),
            log.getUnit(),
            log.getProject() != null ? log.getProject().getId() : null,
            log.getProjectName(),
            log.getPurpose(),
            log.getLoggedBy() != null ? log.getLoggedBy().getId() : null,
            log.getLoggedBy() != null ? log.getLoggedBy().getName() : null,
            log.getCreatedAt()
        );
    }
}
