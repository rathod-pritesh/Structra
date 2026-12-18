# Structra

Structra is a backend REST API for managing construction site teams, built with **Spring Boot** and connected to **TiDB Cloud** (MySQL-compatible).

Right now, the backend handles user authentication, email OTP verification, Google Sign-In, password resets, single-step Admin role assignment, employee attendance, leave management, site inventory & usage logs, projects, and PDF/DOC report uploads.

---

## What's Implemented

### 1. Registration & Email Verification
- **Email OTP:** Users can request a 6-digit verification code (`POST /auth/register/send-otp`) and verify it (`POST /auth/register/verify-otp`) before creating an account. Codes expire after 10 minutes and allow up to 5 attempts.
  - *Dev tip:* If SMTP credentials aren't set in `.env`, the OTP is printed in the server logs so you can still test locally.
- **Sign Up (`POST /auth/register`):** Saves the user with a BCrypt-hashed password and puts the account in `PENDING_ROLE_ASSIGNMENT` status. Roles are assigned by an Admin rather than chosen during signup.

### 2. Login, Google Sign-In & Password Reset
- **Login (`POST /auth/login`):** Checks credentials and returns a Bearer JWT along with basic user details. Only `ACTIVE` accounts can log in—pending or declined accounts are blocked with `403 Forbidden`.
- **Google Sign-In (`POST /auth/google`):** Verifies Google ID tokens. First-time Google users are saved with `PENDING_ROLE_ASSIGNMENT` status; returning `ACTIVE` users get a JWT right away.
- **Password Reset:** Users can request a reset code (`POST /auth/forgot-password`) and set a new password (`POST /auth/reset-password`) after verifying the OTP.
- **Current User (`GET /auth/me`):** Returns the profile of the currently logged-in user.

### 3. Role Assignment & Approval Workflow
Accounts use three roles (`ADMIN`, `SITE_MANAGER`, `EMPLOYEE`) and four statuses (`PENDING_ROLE_ASSIGNMENT`, `PENDING_APPROVAL`, `ACTIVE`, `DECLINED`):

1. **Admin views pending signups:** `GET /approvals/role-assignment-queue`
2. **Admin assigns a role (single-step activation):** `PATCH /approvals/users/{id}/assign-role`
   - Assigning `SITE_MANAGER` or `EMPLOYEE` (with `approve: true`) activates the account immediately as `ACTIVE`.
   - Sending `approve: false` sets status to `DECLINED`.

### 4. Employee Attendance
- `POST /attendance/check-in` (`EMPLOYEE`) — Checks in for the current date (`409` if already checked in today).
- `PATCH /attendance/check-out` (`EMPLOYEE`) — Records check-out time (`404` if not checked in, `409` if already checked out).
- `GET /attendance/my` (`EMPLOYEE`) — Returns the employee's own attendance history.
- `GET /attendance` (`SITE_MANAGER`, `ADMIN`) — Returns all employees' attendance records.

### 5. Leave Management
- `POST /leaves` (`EMPLOYEE`) — Submits a leave request (`PENDING`).
- `GET /leaves/my` (`EMPLOYEE`) — Returns the employee's own leave requests.
- `GET /leaves` (`SITE_MANAGER`, optional `?status=PENDING`) — Lists employee leave requests.
- `PATCH /leaves/{id}/approve` & `PATCH /leaves/{id}/reject` (`SITE_MANAGER`) — Approves or rejects a pending leave request.

### 6. Site Inventory & Usage Logs
- `GET /inventory` (`SITE_MANAGER`, `ADMIN`) — Lists all materials.
- `POST /inventory` (`SITE_MANAGER`) — Adds a new material (`409` on duplicate SKU, `400` on `stock <= 0`).
- `POST /inventory/{id}/deduct` (`SITE_MANAGER`) — Deducts stock for a project (`projectId` or `project` name) and logs usage.
- `GET /inventory/logs` (`SITE_MANAGER`, `ADMIN`, optional `?projectId=` / `?materialId=`) — Lists material deduction logs.
- `GET /inventory/{id}/projects` (`SITE_MANAGER`, `ADMIN`) — Shows total quantity of a material used per project.

### 7. Projects
- `GET /projects` (`SITE_MANAGER`, `ADMIN`) — Lists all projects (newest updated first).
- `POST /projects` (`SITE_MANAGER`) — Creates a project (name, area/city location, deadline, progress, status).
- `PATCH /projects/{id}` (`SITE_MANAGER`) — Updates project progress, status, deadline, or location.
- `GET /projects/{id}/inventory` (`SITE_MANAGER`, `ADMIN`) — Shows materials used in that project and recent logs.

### 8. Site Reports (PDF / DOC)
- `POST /reports` (`SITE_MANAGER`, `multipart/form-data`) — Uploads a `.pdf`, `.doc`, or `.docx` report (up to 25MB) with `title`, `file`, and optional `projectId`.
- `GET /reports` (`ADMIN`, `SITE_MANAGER`, optional `?projectId=`) — Lists uploaded reports.
- `GET /reports/{id}/download` (`ADMIN`, `SITE_MANAGER`) — Streams/downloads the PDF or DOC file.

### 9. Connection Check
- `GET /hello` — Simple endpoint to confirm the backend is up and reachable.

---

## Running Locally

### Prerequisites
- **Java 21**
- **TiDB Cloud** or a MySQL-compatible database
- Maven Wrapper (`mvnw` / `mvnw.cmd`, included in `backend/`)

### 1. Configure Environment Variables
Create a `.env` file inside `backend/`:

```properties
DB_URL=jdbc:mysql://<host>:4000/structra?sslMode=VERIFY_IDENTITY
DB_USERNAME=<username>
DB_PASSWORD=<password>
JWT_SECRET=<base64_secret>

# Optional (for sending real OTP emails via Gmail SMTP)
MAIL_USERNAME=<your_email>
MAIL_PASSWORD=<your_app_password>

# Optional (for validating Google Sign-In audience)
GOOGLE_CLIENT_ID=<your_google_client_id>
```

### 2. Start the Server
From the `backend/` folder:

```powershell
# Windows
.\mvnw.cmd clean spring-boot:run
```

```bash
# macOS / Linux
./mvnw clean spring-boot:run
```

The API will be available at `http://localhost:8080`.

---

## Project Structure

```text
Structra/
└── backend/
    ├── src/main/java/com/example/demo/
    │   ├── config/          # Security rules and BCrypt password encoder
    │   ├── controller/      # Auth, Approval, Attendance, Leave, Inventory, Project, Report, Hello
    │   ├── dto/             # Request and response models
    │   ├── entity/          # JPA entities and enums
    │   ├── exception/       # Account status and global error handling
    │   ├── repository/      # Spring Data JPA repositories
    │   ├── security/        # JWT utilities, auth filter, Google token verifier
    │   └── service/         # Business logic and email/OTP services
    ├── src/main/resources/
    │   └── application.properties
    └── pom.xml
```

---

## Tech Stack
- **Language & Framework:** Java 21, Spring Boot 4.1.2
- **Security:** Spring Security, JJWT (`0.12.6`), BCrypt
- **Database:** Spring Data JPA / Hibernate, TiDB Cloud (MySQL)
- **Email:** Spring Boot Mail (Gmail SMTP)
