-- SkillBridge Academy - Required SQL Queries (Part B)
-- Run after schema.sql and seed.sql with PRAGMA foreign_keys = ON.

-- =====================================================================
-- Q1: Students with pending fees (JOIN across students, enrollments, batches, courses, payments)
-- =====================================================================
SELECT
    s.student_id,
    s.full_name,
    s.email,
    c.course_name,
    b.batch_name,
    e.total_fee,
    COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0) AS amount_paid,
    ROUND(e.total_fee - COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0), 2) AS pending_fee,
    e.due_date
FROM students s
JOIN enrollments e ON e.student_id = s.student_id
JOIN batches     b ON b.batch_id   = e.batch_id
JOIN courses     c ON c.course_id  = b.course_id
LEFT JOIN payments p ON p.enrollment_id = e.enrollment_id
WHERE e.status <> 'Dropped'
GROUP BY e.enrollment_id, s.student_id, s.full_name, s.email, c.course_name, b.batch_name, e.total_fee, e.due_date
HAVING pending_fee > 0
ORDER BY pending_fee DESC, e.due_date ASC;

-- =====================================================================
-- Q2: Revenue per course above a given amount (GROUP BY + HAVING)
-- Threshold example: collected revenue > 20,000
-- =====================================================================
SELECT
    c.course_code,
    c.course_name,
    COUNT(DISTINCT CASE WHEN e.status <> 'Dropped' THEN e.enrollment_id END) AS active_enrollments,
    ROUND(COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0), 2) AS collected_revenue
FROM courses c
JOIN batches     b ON b.course_id  = c.course_id
JOIN enrollments e ON e.batch_id   = b.batch_id
LEFT JOIN payments p ON p.enrollment_id = e.enrollment_id
GROUP BY c.course_id, c.course_code, c.course_name
HAVING collected_revenue > 20000
ORDER BY collected_revenue DESC;

-- =====================================================================
-- Q3: Courses with above-average active enrollment (subquery)
-- =====================================================================
SELECT
    c.course_code,
    c.course_name,
    COUNT(e.enrollment_id) AS active_enrollments
FROM courses c
JOIN batches     b ON b.course_id = c.course_id
JOIN enrollments e ON e.batch_id  = b.batch_id
WHERE e.status <> 'Dropped'
GROUP BY c.course_id, c.course_code, c.course_name
HAVING COUNT(e.enrollment_id) > (
    SELECT AVG(course_count)
    FROM (
        SELECT COUNT(e2.enrollment_id) AS course_count
        FROM courses c2
        LEFT JOIN batches     b2 ON b2.course_id = c2.course_id
        LEFT JOIN enrollments e2 ON e2.batch_id  = b2.batch_id AND e2.status <> 'Dropped'
        GROUP BY c2.course_id
    )
)
ORDER BY active_enrollments DESC;

-- =====================================================================
-- Q4: Verify View (v_enrollment_summary)
-- =====================================================================
SELECT
    enrollment_id,
    student_name,
    course_code,
    batch_name,
    enrollment_status,
    total_fee,
    amount_paid,
    balance_due
FROM v_enrollment_summary
ORDER BY enrollment_id;

-- =====================================================================
-- Q5: Verify Index (idx_enrollments_batch_student) & Query Plan
-- =====================================================================
SELECT name, tbl_name, sql
FROM sqlite_master
WHERE type = 'index' AND name = 'idx_enrollments_batch_student';

EXPLAIN QUERY PLAN
SELECT enrollment_id, student_id, status
FROM enrollments
WHERE batch_id = 1;
