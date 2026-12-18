package com.example.demo.dto;

import java.math.BigDecimal;

public class MaterialProjectUsageResponse {

    private Long projectId;
    private String projectName;
    private BigDecimal totalQuantity;
    private String unit;

    public MaterialProjectUsageResponse(
        Long projectId,
        String projectName,
        BigDecimal totalQuantity,
        String unit
    ) {
        this.projectId = projectId;
        this.projectName = projectName;
        this.totalQuantity = totalQuantity;
        this.unit = unit;
    }

    public Long getProjectId() {
        return projectId;
    }

    public String getProjectName() {
        return projectName;
    }

    public BigDecimal getTotalQuantity() {
        return totalQuantity;
    }

    public String getUnit() {
        return unit;
    }
}
