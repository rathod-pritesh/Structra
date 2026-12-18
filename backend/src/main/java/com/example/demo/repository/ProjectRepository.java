package com.example.demo.repository;

import com.example.demo.entity.Project;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ProjectRepository extends JpaRepository<Project, Long> {

    @EntityGraph(attributePaths = "createdBy")
    List<Project> findAllByOrderByUpdatedAtDescIdDesc();

    Optional<Project> findFirstByNameIgnoreCase(String name);
}
