-- ARMS Database Schema (MySQL)
-- Run this script to create the database and tables.

CREATE DATABASE IF NOT EXISTS arms CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE arms;

-- Users for login and role-based access
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'VIEWER',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Time slots (e.g. 9-10, 10-11)
CREATE TABLE time_slots (
    id INT AUTO_INCREMENT PRIMARY KEY,
    slot_label VARCHAR(50) NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    UNIQUE(slot_label)
);

-- Faculty
CREATE TABLE faculty (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    department VARCHAR(100) NOT NULL,
    max_hours_per_week INT NOT NULL DEFAULT 18,
    mobile_number VARCHAR(20) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Faculty availability: which (day, slot) a faculty is available
CREATE TABLE faculty_availability (
    id INT AUTO_INCREMENT PRIMARY KEY,
    faculty_id INT NOT NULL,
    day_of_week INT NOT NULL COMMENT '1=Mon..7=Sun or 0=Mon..6=Sun per convention',
    slot_id INT NOT NULL,
    FOREIGN KEY (faculty_id) REFERENCES faculty(id) ON DELETE CASCADE,
    FOREIGN KEY (slot_id) REFERENCES time_slots(id) ON DELETE CASCADE,
    UNIQUE(faculty_id, day_of_week, slot_id)
);

-- Subjects
CREATE TABLE subjects (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    code VARCHAR(50) NOT NULL,
    priority INT NOT NULL DEFAULT 0,
    requires_lab TINYINT(1) NOT NULL DEFAULT 0,
    department VARCHAR(100) NOT NULL,
    UNIQUE(code)
);

-- Rooms
CREATE TABLE rooms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    capacity INT NOT NULL DEFAULT 30,
    is_lab TINYINT(1) NOT NULL DEFAULT 0,
    UNIQUE(name)
);

-- Labs (links room to subjects that need it, or lab type)
CREATE TABLE labs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    room_id INT NOT NULL,
    subject_id INT NULL COMMENT 'NULL means general lab',
    FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE SET NULL
);

-- Constraints (unavailability, preferences)
CREATE TABLE constraints (
    id INT AUTO_INCREMENT PRIMARY KEY,
    type VARCHAR(50) NOT NULL COMMENT 'faculty_unavailable, room_unavailable, subject_preference',
    entity_type VARCHAR(30) NOT NULL COMMENT 'faculty, room, subject',
    entity_id INT NOT NULL,
    day_of_week INT NULL,
    slot_id INT NULL,
    academic_cycle VARCHAR(50) NOT NULL,
    notes VARCHAR(500) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Schedule entries (generated timetable)
CREATE TABLE schedule_entries (
    id INT AUTO_INCREMENT PRIMARY KEY,
    faculty_id INT NOT NULL,
    subject_id INT NOT NULL,
    room_id INT NOT NULL,
    slot_id INT NOT NULL,
    day_of_week INT NOT NULL,
    academic_cycle VARCHAR(50) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (faculty_id) REFERENCES faculty(id) ON DELETE CASCADE,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE,
    FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
    FOREIGN KEY (slot_id) REFERENCES time_slots(id) ON DELETE CASCADE,
    UNIQUE KEY uq_slot_room (day_of_week, slot_id, room_id, academic_cycle),
    UNIQUE KEY uq_slot_faculty (day_of_week, slot_id, faculty_id, academic_cycle)
);

-- Historical metrics for adaptive learning
CREATE TABLE historical_metrics (
    id INT AUTO_INCREMENT PRIMARY KEY,
    academic_cycle VARCHAR(50) NOT NULL,
    faculty_id INT NOT NULL,
    subject_id INT NOT NULL,
    utilization_rate DECIMAL(5,2) NULL,
    conflict_count INT NOT NULL DEFAULT 0,
    effectiveness_score DECIMAL(5,2) NULL,
    hours_assigned INT NOT NULL DEFAULT 0,
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (faculty_id) REFERENCES faculty(id) ON DELETE CASCADE,
    FOREIGN KEY (subject_id) REFERENCES subjects(id) ON DELETE CASCADE
);

-- Index for faster lookups
CREATE INDEX idx_schedule_cycle ON schedule_entries(academic_cycle);
CREATE INDEX idx_constraints_cycle ON constraints(academic_cycle);
CREATE INDEX idx_historical_cycle ON historical_metrics(academic_cycle);

-- Default admin user (password: admin123 - change in production)
-- Hash is SHA-256 of "admin123" for demo; use proper salt in production
INSERT INTO users (username, password_hash, role) VALUES
('admin', '240be518fabd2724ddb6f04eeb1b3be744e23935837dae9eb26b6d5c6d4e8c8a', 'ADMIN');

-- Default time slots (Mon-Fri typical hours)
INSERT INTO time_slots (slot_label, start_time, end_time) VALUES
('09:00-10:00', '09:00:00', '10:00:00'),
('10:00-11:00', '10:00:00', '11:00:00'),
('11:00-12:00', '11:00:00', '12:00:00'),
('12:00-13:00', '12:00:00', '13:00:00'),
('14:00-15:00', '14:00:00', '15:00:00'),
('15:00-16:00', '15:00:00', '16:00:00');
