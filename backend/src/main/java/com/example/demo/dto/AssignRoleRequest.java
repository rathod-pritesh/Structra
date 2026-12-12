package com.example.demo.dto;

public class AssignRoleRequest {

    private String role;
    private Boolean approve;

    public AssignRoleRequest() {
    }

    public String getRole() {
        return role;
    }

    public void setRole(String role) {
        this.role = role;
    }

    public Boolean getApprove() {
        return approve;
    }

    public void setApprove(Boolean approve) {
        this.approve = approve;
    }
}
