# Structra

Structra is a full-stack construction site & workforce management application with a **Flutter** mobile frontend (`frontend_flutter/`) and a **Spring Boot** REST API backend (`backend/`) connected to **TiDB Cloud** (MySQL-compatible).

---

## Roles & Access

| Role | Capabilities |
|---|---|
| **ADMIN** | Assigns roles (`EMPLOYEE` / `SITE_MANAGER`) and approves or declines pending signups; views read-only Projects, Stock & Usage Logs, Employee Attendance, and Project Reports. |
| **SITE_MANAGER** | Creates & updates Projects, manages Site Inventory & Material Deductions, uploads & views PDF/DOC/DOCX Project Reports (up to 5 MB in app / TiDB 6 MB row limit), reviews Employee Leave requests, and views Employee Attendance. |
| **EMPLOYEE** | Marks daily Check-In / Check-Out, views own Attendance History, and applies for & tracks Leave requests. |

---

## Flutter Frontend (`frontend_flutter/`)

- **Branding & UI:** Structra Deep Navy (`#1B2A4A`), Construction Amber (`#EA6A20`), and Alabaster (`#F7F9FC`) theme with animated `SplashScreen`, persistent `StructraTopBar` branding, toast notifications, and pull-to-refresh lists.
- **Authentication & Session Management:**
  - 3-step registration with email OTP verification (`send-otp` → `verify-otp` → `register` into `PENDING_ROLE_ASSIGNMENT`).
  - Email/password login, Google Sign-In (`200` active session vs `201` pending Admin assignment), and OTP-based Forgot/Reset Password.
  - Secure JWT storage (`flutter_secure_storage`), startup session restoration via `GET /auth/me`, and automatic `401` session-expiration redirect to Login.
- **Role Dashboards:**
  - **Employee (`EmployeeShell`):** Daily Check-In / Check-Out with server-date tracking, Attendance History, and Leave Application with date picker (`PENDING` / `APPROVED` / `REJECTED`).
  - **Site Manager (`ManagerShell`):** Project creation/progress updates & project-wise material usage, Site Inventory & Stock Deduction with low-stock alerts and usage history filters, Leave approval/rejection with confirmation, global Attendance Log, and PDF/DOC/DOCX Report Upload & Download.
  - **Admin (`AdminShell`):** Pending Role Assignment queue (`EMPLOYEE` / `SITE_MANAGER` or Decline), read-only Projects, Stock & Usage Logs, Attendance Overview, and Project Reports viewer/downloader.

---

## Backend API (`backend/`)

### 1. Registration & Email Verification
- `POST /auth/register/send-otp` — Sends a 6-digit verification code (10-minute expiry, max 5 attempts). If SMTP is not configured in `.env`, the OTP is logged in the backend console.
- `POST /auth/register/verify-otp` — Verifies OTP and returns a short-lived `verificationToken`.
- `POST /auth/register` — Creates a BCrypt-hashed user in `PENDING_ROLE_ASSIGNMENT` status.

### 2. Login, Google Sign-In & Password Reset
- `POST /auth/login` — Authenticates `ACTIVE` users and returns a 15-minute Bearer JWT (`403` with status code for `PENDING_ROLE_ASSIGNMENT`, `PENDING_APPROVAL`, or `DECLINED`).
- `POST /auth/google` — Verifies Google ID tokens (`200` JWT for active users, `201` pending user for first-time signups, `403` for non-active accounts).
- `POST /auth/forgot-password` & `POST /auth/reset-password` — OTP-verified password reset.
- `GET /auth/me` — Returns the authenticated user's profile and role.

### 3. Role Assignment & Approval Workflow
- `GET /approvals/role-assignment-queue` (`ADMIN`) — Lists accounts in `PENDING_ROLE_ASSIGNMENT`.
- `PATCH /approvals/users/{id}/assign-role` (`ADMIN`) — Assigns `EMPLOYEE` or `SITE_MANAGER` (`approve: true` activates immediately to `ACTIVE`; `approve: false` sets `DECLINED`).

### 4. Employee Attendance
- `POST /attendance/check-in` (`EMPLOYEE`) — Marks check-in (`409` if already checked in today).
- `PATCH /attendance/check-out` (`EMPLOYEE`) — Records check-out (`404` if not checked in, `409` if already checked out).
- `GET /attendance/my` (`EMPLOYEE`) — Returns the employee's attendance history.
- `GET /attendance` (`SITE_MANAGER`, `ADMIN`) — Returns all employees' attendance records.

### 5. Leave Management
- `POST /leaves` (`EMPLOYEE`) — Submits a leave request (`PENDING`).
- `GET /leaves/my` (`EMPLOYEE`) — Returns the employee's own leave requests.
- `GET /leaves` (`SITE_MANAGER`, optional `?status=PENDING|APPROVED|REJECTED`) — Lists leave requests.
- `PATCH /leaves/{id}/approve` & `PATCH /leaves/{id}/reject` (`SITE_MANAGER`) — Approves or rejects a pending request.

### 6. Site Inventory & Usage Logs
- `GET /inventory` (`SITE_MANAGER`, `ADMIN`) — Lists all materials.
- `POST /inventory` (`SITE_MANAGER`) — Adds a material (`409` on duplicate SKU, `400` on `stock <= 0`).
- `POST /inventory/{id}/deduct` (`SITE_MANAGER`) — Deducts stock for a project and creates a usage log.
- `GET /inventory/logs` (`SITE_MANAGER`, `ADMIN`, optional `?projectId=` / `?materialId=`) — Lists material deduction logs.
- `GET /inventory/{id}/projects` (`SITE_MANAGER`, `ADMIN`) — Shows total quantity of a material used per project.

### 7. Projects
- `GET /projects` (`SITE_MANAGER`, `ADMIN`) — Lists all projects.
- `POST /projects` (`SITE_MANAGER`) — Creates a project.
- `PATCH /projects/{id}` (`SITE_MANAGER`) — Updates progress, status, deadline, or location.
- `GET /projects/{id}/inventory` (`SITE_MANAGER`, `ADMIN`) — Shows materials used in that project and recent logs.

### 8. Site Reports (PDF / DOC / DOCX)
- `POST /reports` (`SITE_MANAGER`, `multipart/form-data`) — Uploads a `.pdf`, `.doc`, or `.docx` report with `title`, `file`, and optional `projectId` (Flutter enforces a 5 MB max file size to stay within TiDB Cloud's 6 MB row limit).
- `GET /reports` (`ADMIN`, `SITE_MANAGER`, optional `?projectId=`) — Lists uploaded reports.
- `GET /reports/{id}/download` (`ADMIN`, `SITE_MANAGER`) — Streams/downloads the report file.

### 9. Health Check
- `GET /hello` — Simple endpoint to confirm the backend is reachable.

---

## Running Locally

### 1. Backend (`backend/`)
**Prerequisites:** Java 21, TiDB Cloud (or MySQL-compatible DB), Maven Wrapper (`mvnw` / `mvnw.cmd`).

Create `backend/.env`:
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

Start the server:
```powershell
cd backend
.\mvnw.cmd clean spring-boot:run
```
The API runs on `http://localhost:8080`.

### 2. Flutter App (`frontend_flutter/`)
**Prerequisites:** Flutter SDK, Android SDK / physical Android device (with USB debugging) or Android Emulator.

- **Physical Android Device (USB):**
  ```powershell
  adb reverse tcp:8080 tcp:8080
  cd frontend_flutter
  flutter run
  ```
- **Android Emulator:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
  ```
- **Physical Device over Wi-Fi LAN:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://<YOUR_PC_LAN_IP>:8080
  ```

### 3. Flutter Static Analysis & Automated Tests
```powershell
cd frontend_flutter
flutter analyze
flutter test
```

---

## Project Structure

```text
Structra/
├── backend/
│   ├── src/main/java/com/example/demo/
│   │   ├── config/          # Security rules and BCrypt password encoder
│   │   ├── controller/      # Auth, Approval, Attendance, Leave, Inventory, Project, Report, Hello
│   │   ├── dto/             # Request and response models
│   │   ├── entity/          # JPA entities and enums
│   │   ├── exception/       # Account status and global error handling
│   │   ├── repository/      # Spring Data JPA repositories
│   │   ├── security/        # JWT utilities, auth filter, Google token verifier
│   │   └── service/         # Business logic and email/OTP services
│   ├── src/main/resources/
│   │   └── application.properties
│   └── pom.xml
│
└── frontend_flutter/
    ├── assets/images/       # Structra logo asset
    ├── lib/
    │   ├── constants/       # API endpoints, colors, role helpers
    │   ├── screens/         # Splash, Login, Register, Reset Password, Profile, Employee/Manager/Admin shells
    │   ├── services/        # ApiClient, TokenStorage, Auth, Project, Inventory, Attendance, Leave, Report services
    │   ├── state/           # AppState (ChangeNotifier)
    │   ├── utils/           # Input validators
    │   └── widgets/         # Shared Structra, Project, Inventory, and Report UI components
    ├── test/                # Unit & widget tests (auth, projects, inventory, attendance, leaves, reports)
    └── pubspec.yaml
```

---

## Tech Stack
- **Frontend:** Flutter, Dart, `http`, `flutter_secure_storage`, `google_sign_in`, `file_picker`, `open_filex`, `path_provider`
- **Backend:** Java 21, Spring Boot 4.1.2, Spring Security, JJWT (`0.12.6`), BCrypt, Spring Boot Mail
- **Database:** Spring Data JPA / Hibernate, TiDB Cloud (MySQL)
