-- =====================================================================
--  Student Organization Activity Approval System (SOAAS)
--  MySQL 8 / MariaDB 10.4+ schema
--
--  Create the database first (phpMyAdmin or MySQL shell):
--      CREATE DATABASE soaas_db CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
--  Then import this file into soaas_db, followed by sample_data.sql.
--  User accounts are created with:  python backend/seed.py
--
--  Activity status flow
--      available --(student reserves)--> reserved --(admin approves)--> approved
--      reserved  --(admin rejects / student cancels / auto-release)--> available
--      approved  --(admin revokes)--> reserved
-- =====================================================================

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS events;
DROP TABLE IF EXISTS sessions;
DROP TABLE IF EXISTS activities;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS organizations;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE organizations (
    org_id      INT AUTO_INCREMENT PRIMARY KEY,
    org_name    VARCHAR(150) NOT NULL UNIQUE,
    acronym     VARCHAR(20)  NOT NULL,
    adviser     VARCHAR(120) NULL,
    created_at  DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE users (
    user_id       INT AUTO_INCREMENT PRIMARY KEY,
    id_number     VARCHAR(30)  NOT NULL UNIQUE,
    full_name     VARCHAR(120) NOT NULL,
    email         VARCHAR(120) NULL,
    password_hash VARCHAR(255) NOT NULL,
    role          ENUM('student','admin') NOT NULL DEFAULT 'student',
    course        VARCHAR(60)  NULL,
    year_level    INT          NULL,
    org_id        INT          NULL,
    is_active     INT          NOT NULL DEFAULT 1,
    created_at    DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_users_org FOREIGN KEY (org_id)
        REFERENCES organizations(org_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE activities (
    activity_id         INT AUTO_INCREMENT PRIMARY KEY,
    title               VARCHAR(150) NOT NULL,
    description         TEXT NULL,
    venue               VARCHAR(120) NOT NULL,
    activity_date       DATE NOT NULL,
    start_time          TIME NOT NULL,
    end_time            TIME NOT NULL,
    status              ENUM('available','reserved','approved') NOT NULL DEFAULT 'available',
    assigned_student_id INT NULL,
    org_id              INT NULL,
    purpose             TEXT NULL,
    proposal_version    INT NOT NULL DEFAULT 0,
    reserved_at         DATETIME NULL,
    approval_deadline   DATE NULL,
    approved_by         INT NULL,
    approved_at         DATETIME NULL,
    remarks             VARCHAR(255) NULL,
    created_by          INT NULL,
    created_at          DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_act_student  FOREIGN KEY (assigned_student_id) REFERENCES users(user_id) ON DELETE SET NULL,
    CONSTRAINT fk_act_org      FOREIGN KEY (org_id)              REFERENCES organizations(org_id) ON DELETE SET NULL,
    CONSTRAINT fk_act_approver FOREIGN KEY (approved_by)         REFERENCES users(user_id) ON DELETE SET NULL,
    CONSTRAINT fk_act_creator  FOREIGN KEY (created_by)          REFERENCES users(user_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_activities_status ON activities (status);
CREATE INDEX idx_activities_date   ON activities (activity_date);

-- Login sessions: only a SHA-256 hash of each bearer token is stored
CREATE TABLE sessions (
    session_id  INT AUTO_INCREMENT PRIMARY KEY,
    token_hash  CHAR(64) NOT NULL UNIQUE,
    user_id     INT NOT NULL,
    created_at  DATETIME NOT NULL,
    expires_at  DATETIME NOT NULL,
    revoked_at  DATETIME NULL,
    CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Structured workflow + automation event log
CREATE TABLE events (
    event_id    INT AUTO_INCREMENT PRIMARY KEY,
    activity_id INT NULL,
    user_id     INT NULL,
    event_type  VARCHAR(40) NOT NULL,
    attempt     INT NOT NULL DEFAULT 1,
    status      VARCHAR(20) NOT NULL,
    detail      VARCHAR(255) NULL,
    created_at  DATETIME NOT NULL,
    CONSTRAINT fk_events_activity FOREIGN KEY (activity_id) REFERENCES activities(activity_id) ON DELETE SET NULL,
    CONSTRAINT fk_events_user     FOREIGN KEY (user_id)     REFERENCES users(user_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE INDEX idx_events_activity ON events (activity_id);
