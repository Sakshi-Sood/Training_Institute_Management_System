-- Synthetic sample data for SkillBridge Academy (no real client or employee data)
PRAGMA foreign_keys = ON;

INSERT INTO courses (course_code, course_name, category, duration_weeks, standard_fee, is_active) VALUES
('SF-ADM-101',  'Salesforce Admin & Flow Mastery',    'Salesforce', 6,  18000.00, 1),
('SF-PD1-201',  'Salesforce Platform Developer I',    'Salesforce', 8,  25000.00, 1),
('CLD-AWS-101', 'AWS Cloud Architect Essentials',     'Cloud',      8,  28000.00, 1),
('DAI-ENG-101', 'Data Engineering & AI Foundations',  'Data & AI',  10, 32000.00, 1);

INSERT INTO trainers (full_name, email, phone, specialization, experience_years, is_active) VALUES
('Ananya Rao',      'ananya.rao@example.com',      '+91-9000100001', 'Salesforce', 9,  1),
('Vikram Kulkarni', 'vikram.kulkarni@example.com', '+91-9000100002', 'Cloud',      11, 1),
('Meera Nair',      'meera.nair@example.com',      '+91-9000100003', 'Data & AI',  7,  1);

INSERT INTO students (full_name, email, phone, city, date_of_birth, education_level, status) VALUES
('Aarav Sharma',      'aarav.sharma01@example.com',      '+91-9000200001', 'Bengaluru', '2001-03-14', 'Undergraduate',        'Active'),
('Diya Patel',        'diya.patel02@example.com',        '+91-9000200002', 'Mumbai',    '2000-07-22', 'Graduate',             'Active'),
('Rohan Verma',       'rohan.verma03@example.com',       '+91-9000200003', 'Pune',      '1999-11-05', 'Working Professional', 'Active'),
('Ananya Iyer',       'ananya.iyer04@example.com',       '+91-9000200004', 'Chennai',   '2002-01-19', 'Undergraduate',        'Active'),
('Kabir Mehta',       'kabir.mehta05@example.com',       '+91-9000200005', 'Hyderabad', '1998-09-28', 'Working Professional', 'Active'),
('Sneha Reddy',       'sneha.reddy06@example.com',       '+91-9000200006', 'Hyderabad', '2001-05-11', 'Graduate',             'Active'),
('Arjun Nair',        'arjun.nair07@example.com',        '+91-9000200007', 'Kochi',     '2000-12-30', 'Graduate',             'Active'),
('Ishita Joshi',      'ishita.joshi08@example.com',      '+91-9000200008', 'Pune',      '2003-04-08', 'Undergraduate',        'Active'),
('Vivaan Gupta',      'vivaan.gupta09@example.com',      '+91-9000200009', 'Delhi',     '1997-08-17', 'Working Professional', 'Active'),
('Kavya Menon',       'kavya.menon10@example.com',       '+91-9000200010', 'Bengaluru', '2001-10-03', 'Graduate',             'Active');

INSERT INTO batches (batch_name, course_id, trainer_id, delivery_mode, start_date, end_date, max_capacity, platform_or_room, status) VALUES
('SF-ADM-Q1-Online',    1, 1, 'Online',    '2027-01-05', '2027-02-16', 25, 'Zoom - Room A',            'Open'),
('SF-PD1-Q1-Classroom', 2, 1, 'Classroom', '2027-01-10', '2027-03-07', 20, 'Bengaluru Lab-204',        'Open'),
('CLD-AWS-Q1-Online',   3, 2, 'Online',    '2027-01-12', '2027-03-09', 20, 'Google Meet - Cloud Hub',  'Open'),
('DAI-ENG-Q1-Classroom',4, 3, 'Classroom', '2027-01-15', '2027-03-26', 15, 'Hyderabad Room-302',       'Open');

-- 10 enrollments across 4 courses:
--   SF-ADM-101: 4 active (above average)
--   SF-PD1-201: 3 active (above average)
--   CLD-AWS-101: 1 active
--   DAI-ENG-101: 1 active + 1 Dropped
INSERT INTO enrollments (student_id, batch_id, enrollment_date, status, drop_reason, total_fee, due_date) VALUES
(1,  1, '2026-12-01', 'Enrolled',  NULL,                       18000.00, '2027-01-10'),
(2,  1, '2026-12-02', 'Enrolled',  NULL,                       18000.00, '2027-01-10'),
(3,  1, '2026-12-03', 'Completed', NULL,                       18000.00, '2026-12-20'),
(4,  1, '2026-12-04', 'Enrolled',  NULL,                       18000.00, '2027-01-12'),
(5,  2, '2026-12-05', 'Enrolled',  NULL,                       25000.00, '2027-01-15'),
(6,  2, '2026-12-06', 'Enrolled',  NULL,                       25000.00, '2027-01-15'),
(7,  2, '2026-12-07', 'Completed', NULL,                       25000.00, '2026-12-22'),
(8,  3, '2026-12-08', 'Enrolled',  NULL,                       28000.00, '2027-01-18'),
(9,  4, '2026-12-09', 'Enrolled',  NULL,                       32000.00, '2027-01-20'),
(10, 4, '2026-12-10', 'Dropped',   'Relocated to another city',32000.00, '2027-01-20');

-- Payments (students 2, 4, 5, 8, 9 intentionally retain pending balances)
INSERT INTO payments (enrollment_id, amount, payment_date, payment_method, status, transaction_ref) VALUES
(1, 18000.00, '2026-12-02', 'UPI',           'Completed', 'TXN-SQL-1001'),
(2,  9000.00, '2026-12-03', 'Credit Card',   'Completed', 'TXN-SQL-1002'),
(3, 18000.00, '2026-12-04', 'Bank Transfer', 'Completed', 'TXN-SQL-1003'),
(4, 10000.00, '2026-12-05', 'UPI',           'Completed', 'TXN-SQL-1004'),
(5, 15000.00, '2026-12-06', 'Debit Card',    'Completed', 'TXN-SQL-1005'),
(6, 25000.00, '2026-12-07', 'Bank Transfer', 'Completed', 'TXN-SQL-1006'),
(7, 25000.00, '2026-12-08', 'UPI',           'Completed', 'TXN-SQL-1007'),
(8, 12000.00, '2026-12-09', 'Credit Card',   'Completed', 'TXN-SQL-1008'),
(9, 10000.00, '2026-12-10', 'UPI',           'Completed', 'TXN-SQL-1009');
