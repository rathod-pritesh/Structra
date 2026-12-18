package com.example.demo.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public class InventoryItemResponse {

    private Long id;
    private String name;
    private String sku;
    private String category;
    private BigDecimal stock;
    private String unit;
    private BigDecimal minBuffer;
    private String location;
    private Long createdBy;
    private LocalDateTime updatedAt;

    public InventoryItemResponse(
        Long id,
        String name,
        String sku,
        String category,
        BigDecimal stock,
        String unit,
        BigDecimal minBuffer,
        String location,
        Long createdBy,
        LocalDateTime updatedAt
    ) {
        this.id = id;
        this.name = name;
        this.sku = sku;
        this.category = category;
        this.stock = stock;
        this.unit = unit;
        this.minBuffer = minBuffer;
        this.location = location;
        this.createdBy = createdBy;
        this.updatedAt = updatedAt;
    }

    public Long getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public String getSku() {
        return sku;
    }

    public String getCategory() {
        return category;
    }

    public BigDecimal getStock() {
        return stock;
    }

    public String getUnit() {
        return unit;
    }

    public BigDecimal getMinBuffer() {
        return minBuffer;
    }

    public String getLocation() {
        return location;
    }

    public Long getCreatedBy() {
        return createdBy;
    }

    public LocalDateTime getUpdatedAt() {
        return updatedAt;
    }
}
