-- SkillBridge Academy - Training Institute Management System (SQLite 3NF Schema)
-- Enforces Primary Keys, Foreign Keys, Unique Keys, and CHECK constraints.

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS students (
    student_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name        TEXT    NOT NULL CHECK (length(trim(full_name)) > 0),
    email            TEXT    NOT NULL UNIQUE CHECK (email LIKE '%@%.%'),
    phone            TEXT,
    city             TEXT,
    date_of_birth    TEXT,
    education_level  TEXT    CHECK (education_level IN ('High School', 'Undergraduate', 'Graduate', 'Working Professional')),
    status           TEXT    NOT NULL DEFAULT 'Active'
                             CHECK (status IN ('Active', 'Inactive', 'Graduated')),
    created_at       TEXT    NOT NULL DEFAULT (date('now'))
);

CREATE TABLE IF NOT EXISTS courses (
    course_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    course_code      TEXT    NOT NULL UNIQUE CHECK (length(trim(course_code)) > 0),
    course_name      TEXT    NOT NULL CHECK (length(trim(course_name)) > 0),
    category         TEXT    NOT NULL CHECK (category IN ('Salesforce', 'Cloud', 'Data & AI', 'Full Stack', 'DevOps')),
    duration_weeks   INTEGER NOT NULL CHECK (duration_weeks > 0),
    standard_fee     REAL    NOT NULL CHECK (standard_fee >= 0),
    is_active        INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE IF NOT EXISTS trainers (
    trainer_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name        TEXT    NOT NULL CHECK (length(trim(full_name)) > 0),
    email            TEXT    NOT NULL UNIQUE CHECK (email LIKE '%@%.%'),
    phone            TEXT,
    specialization   TEXT    NOT NULL CHECK (specialization IN ('Salesforce', 'Cloud', 'Data & AI', 'Full Stack', 'DevOps')),
    experience_years INTEGER NOT NULL DEFAULT 0 CHECK (experience_years >= 0),
    is_active        INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1))
);

CREATE TABLE IF NOT EXISTS batches (
    batch_id         INTEGER PRIMARY KEY AUTOINCREMENT,
    batch_name       TEXT    NOT NULL UNIQUE CHECK (length(trim(batch_name)) > 0),
    course_id        INTEGER NOT NULL,
    trainer_id       INTEGER,
    delivery_mode    TEXT    NOT NULL CHECK (delivery_mode IN ('Online', 'Classroom')),
    start_date       TEXT    NOT NULL,
    end_date         TEXT    NOT NULL,
    max_capacity     INTEGER NOT NULL CHECK (max_capacity > 0),
    platform_or_room TEXT,
    status           TEXT    NOT NULL DEFAULT 'Open'
                             CHECK (status IN ('Planned', 'Open', 'In Progress', 'Completed', 'Cancelled')),
    CHECK (end_date > start_date),
    FOREIGN KEY (course_id)  REFERENCES courses(course_id)   ON DELETE RESTRICT,
    FOREIGN KEY (trainer_id) REFERENCES trainers(trainer_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS enrollments (
    enrollment_id    INTEGER PRIMARY KEY AUTOINCREMENT,
    student_id       INTEGER NOT NULL,
    batch_id         INTEGER NOT NULL,
    enrollment_date  TEXT    NOT NULL DEFAULT (date('now')),
    status           TEXT    NOT NULL DEFAULT 'Enrolled'
                             CHECK (status IN ('Enrolled', 'Waitlisted', 'Completed', 'Dropped')),
    drop_reason      TEXT,
    total_fee        REAL    NOT NULL CHECK (total_fee >= 0),
    due_date         TEXT    NOT NULL,
    CHECK (status <> 'Dropped' OR (drop_reason IS NOT NULL AND length(trim(drop_reason)) > 0)),
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE RESTRICT,
    FOREIGN KEY (batch_id)   REFERENCES batches(batch_id)    ON DELETE RESTRICT
);

-- Partial UNIQUE index: blocks duplicate active enrollments while allowing re-enrollment after Drop
-- (matches Salesforce EnrollmentTrigger behavior).
CREATE UNIQUE INDEX IF NOT EXISTS idx_enrollments_active_unique
    ON enrollments (student_id, batch_id)
    WHERE status <> 'Dropped';

CREATE TABLE IF NOT EXISTS payments (
    payment_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    enrollment_id    INTEGER NOT NULL,
    amount           REAL    NOT NULL CHECK (amount > 0),
    payment_date     TEXT    NOT NULL DEFAULT (date('now')),
    payment_method   TEXT    NOT NULL CHECK (payment_method IN ('UPI', 'Credit Card', 'Debit Card', 'Bank Transfer', 'Cash', 'Cheque')),
    status           TEXT    NOT NULL DEFAULT 'Completed'
                             CHECK (status IN ('Pending', 'Completed', 'Failed', 'Refunded')),
    transaction_ref  TEXT    NOT NULL UNIQUE CHECK (length(trim(transaction_ref)) > 0),
    FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id) ON DELETE RESTRICT
);

-- Required Index: accelerates duplicate/capacity lookups on enrollments by (batch_id, student_id)
CREATE INDEX IF NOT EXISTS idx_enrollments_batch_student
    ON enrollments (batch_id, student_id);

-- Required View: live enrollment financial summary (avoids storing derived balance_due / amount_paid)
CREATE VIEW IF NOT EXISTS v_enrollment_summary AS
SELECT
    e.enrollment_id,
    s.student_id,
    s.full_name                                               AS student_name,
    s.email                                                   AS student_email,
    c.course_code,
    c.course_name,
    b.batch_id,
    b.batch_name,
    b.delivery_mode,
    t.full_name                                               AS trainer_name,
    e.enrollment_date,
    e.status                                                  AS enrollment_status,
    e.drop_reason,
    e.total_fee,
    COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0) AS amount_paid,
    CASE
        WHEN e.status = 'Dropped' THEN 0.0
        ELSE ROUND(e.total_fee - COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0), 2)
    END                                                       AS balance_due,
    e.due_date
FROM enrollments e
JOIN students s ON s.student_id = e.student_id
JOIN batches  b ON b.batch_id   = e.batch_id
JOIN courses  c ON c.course_id  = b.course_id
LEFT JOIN trainers t ON t.trainer_id = b.trainer_id
LEFT JOIN payments p ON p.enrollment_id = e.enrollment_id
GROUP BY
    e.enrollment_id, s.student_id, s.full_name, s.email,
    c.course_code, c.course_name, b.batch_id, b.batch_name,
    b.delivery_mode, t.full_name, e.enrollment_date,
    e.status, e.drop_reason, e.total_fee, e.due_date;
