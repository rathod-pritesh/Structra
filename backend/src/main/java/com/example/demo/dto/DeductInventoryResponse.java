package com.example.demo.dto;

public class DeductInventoryResponse {

    private InventoryItemResponse item;
    private InventoryLogResponse log;

    public DeductInventoryResponse(InventoryItemResponse item, InventoryLogResponse log) {
        this.item = item;
        this.log = log;
    }

    public InventoryItemResponse getItem() {
        return item;
    }

    public InventoryLogResponse getLog() {
        return log;
    }
}
