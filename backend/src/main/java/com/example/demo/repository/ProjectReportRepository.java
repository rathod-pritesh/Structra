package com.example.demo.repository;

import com.example.demo.entity.ProjectReport;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ProjectReportRepository extends JpaRepository<ProjectReport, Long> {

    @EntityGraph(attributePaths = {"project", "uploadedBy"})
    List<ProjectReport> findAllByOrderByCreatedAtDescIdDesc();

    @EntityGraph(attributePaths = {"project", "uploadedBy"})
    List<ProjectReport> findByProjectIdOrderByCreatedAtDescIdDesc(Long projectId);
}
