package com.example.demo.repository;

import com.example.demo.entity.InventoryItem;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface InventoryItemRepository extends JpaRepository<InventoryItem, Long> {

    boolean existsBySkuIgnoreCase(String sku);

    @EntityGraph(attributePaths = "createdBy")
    List<InventoryItem> findAllByOrderByUpdatedAtDescIdDesc();
}
