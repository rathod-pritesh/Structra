package com.example.demo.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public class InventoryLogResponse {

    private Long id;
    private Long materialId;
    private String materialName;
    private BigDecimal quantity;
    private String unit;
    private Long projectId;
    private String projectName;
    private String purpose;
    private Long loggedBy;
    private String loggedByName;
    private LocalDateTime createdAt;

    public InventoryLogResponse(
        Long id,
        Long materialId,
        String materialName,
        BigDecimal quantity,
        String unit,
        Long projectId,
        String projectName,
        String purpose,
        Long loggedBy,
        String loggedByName,
        LocalDateTime createdAt
    ) {
        this.id = id;
        this.materialId = materialId;
        this.materialName = materialName;
        this.quantity = quantity;
        this.unit = unit;
        this.projectId = projectId;
        this.projectName = projectName;
        this.purpose = purpose;
        this.loggedBy = loggedBy;
        this.loggedByName = loggedByName;
        this.createdAt = createdAt;
    }

    public Long getId() {
        return id;
    }

    public Long getMaterialId() {
        return materialId;
    }

    public String getMaterialName() {
        return materialName;
    }

    public BigDecimal getQuantity() {
        return quantity;
    }

    public String getUnit() {
        return unit;
    }

    public Long getProjectId() {
        return projectId;
    }

    public String getProjectName() {
        return projectName;
    }

    public String getPurpose() {
        return purpose;
    }

    public Long getLoggedBy() {
        return loggedBy;
    }

    public String getLoggedByName() {
        return loggedByName;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }
}
