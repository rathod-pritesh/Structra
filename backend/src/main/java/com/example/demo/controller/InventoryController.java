package com.example.demo.controller;

import com.example.demo.dto.*;
import com.example.demo.service.InventoryService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/inventory")
public class InventoryController {

    private final InventoryService inventoryService;

    public InventoryController(InventoryService inventoryService) {
        this.inventoryService = inventoryService;
    }

    @GetMapping
    @PreAuthorize("hasAnyRole('SITE_MANAGER', 'ADMIN')")
    public ResponseEntity<List<InventoryItemResponse>> getAllItems() {
        return ResponseEntity.ok(inventoryService.getAllItems());
    }

    @PostMapping
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<InventoryItemResponse> createItem(
        @Valid @RequestBody CreateInventoryItemRequest request,
        Authentication authentication
    ) {
        InventoryItemResponse created = inventoryService.createItem(request, authentication.getName());
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    @PostMapping("/{id}/deduct")
    @PreAuthorize("hasRole('SITE_MANAGER')")
    public ResponseEntity<DeductInventoryResponse> deductStock(
        @PathVariable Long id,
        @Valid @RequestBody DeductInventoryRequest request,
        Authentication authentication
    ) {
        return ResponseEntity.ok(
            inventoryService.deductStock(id, request, authentication.getName())
        );
    }

    @GetMapping("/logs")
    @PreAuthorize("hasAnyRole('SITE_MANAGER', 'ADMIN')")
    public ResponseEntity<List<InventoryLogResponse>> getAllLogs(
        @RequestParam(required = false) Long projectId,
        @RequestParam(required = false) Long materialId
    ) {
        return ResponseEntity.ok(inventoryService.getLogs(projectId, materialId));
    }

    @GetMapping("/{id}/projects")
    @PreAuthorize("hasAnyRole('SITE_MANAGER', 'ADMIN')")
    public ResponseEntity<List<MaterialProjectUsageResponse>> getProjectUsageByMaterial(
        @PathVariable Long id
    ) {
        return ResponseEntity.ok(inventoryService.getProjectUsageByMaterial(id));
    }
}
