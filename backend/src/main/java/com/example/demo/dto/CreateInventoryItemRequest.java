package com.example.demo.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public class CreateInventoryItemRequest {

    @NotBlank(message = "Material name is required")
    @Size(max = 150)
    private String name;

    @NotBlank(message = "SKU is required")
    @Size(max = 80)
    private String sku;

    @NotBlank(message = "Category is required")
    @Size(max = 60)
    private String category;

    @NotNull(message = "Stock is required")
    private BigDecimal stock;

    @NotBlank(message = "Unit is required")
    @Size(max = 40)
    private String unit;

    private BigDecimal minBuffer;

    @NotBlank(message = "Location is required")
    @Size(max = 150)
    private String location;

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getSku() {
        return sku;
    }

    public void setSku(String sku) {
        this.sku = sku;
    }

    public String getCategory() {
        return category;
    }

    public void setCategory(String category) {
        this.category = category;
    }

    public BigDecimal getStock() {
        return stock;
    }

    public void setStock(BigDecimal stock) {
        this.stock = stock;
    }

    public String getUnit() {
        return unit;
    }

    public void setUnit(String unit) {
        this.unit = unit;
    }

    public BigDecimal getMinBuffer() {
        return minBuffer;
    }

    public void setMinBuffer(BigDecimal minBuffer) {
        this.minBuffer = minBuffer;
    }

    public String getLocation() {
        return location;
    }

    public void setLocation(String location) {
        this.location = location;
    }
}
