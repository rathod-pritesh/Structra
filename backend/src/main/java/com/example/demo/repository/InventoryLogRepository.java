package com.example.demo.repository;

import com.example.demo.entity.InventoryLog;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface InventoryLogRepository extends JpaRepository<InventoryLog, Long> {

    @EntityGraph(attributePaths = {"material", "loggedBy", "project"})
    List<InventoryLog> findAllByOrderByCreatedAtDescIdDesc();

    @EntityGraph(attributePaths = {"material", "loggedBy", "project"})
    List<InventoryLog> findByProjectIdOrderByCreatedAtDescIdDesc(Long projectId);

    @EntityGraph(attributePaths = {"material", "loggedBy", "project"})
    List<InventoryLog> findByMaterialIdOrderByCreatedAtDescIdDesc(Long materialId);
}
