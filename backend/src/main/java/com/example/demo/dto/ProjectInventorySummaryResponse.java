package com.example.demo.dto;

import java.math.BigDecimal;
import java.util.List;

public class ProjectInventorySummaryResponse {

    private Long projectId;
    private String projectName;
    private List<MaterialUsageItem> materialsUsed;
    private List<InventoryLogResponse> recentLogs;

    public ProjectInventorySummaryResponse(
        Long projectId,
        String projectName,
        List<MaterialUsageItem> materialsUsed,
        List<InventoryLogResponse> recentLogs
    ) {
        this.projectId = projectId;
        this.projectName = projectName;
        this.materialsUsed = materialsUsed;
        this.recentLogs = recentLogs;
    }

    public Long getProjectId() {
        return projectId;
    }

    public String getProjectName() {
        return projectName;
    }

    public List<MaterialUsageItem> getMaterialsUsed() {
        return materialsUsed;
    }

    public List<InventoryLogResponse> getRecentLogs() {
        return recentLogs;
    }

    public record MaterialUsageItem(
        Long materialId,
        String materialName,
        String sku,
        String category,
        String unit,
        BigDecimal totalQuantityUsed
    ) {
    }
}
