# Part B — SQL Verification Output

- **Database**: `part_b/data/skillbridge.db` (SQLite `3.50.4`, `PRAGMA foreign_keys = ON`)
- **Seed Counts**: `4` courses, `3` trainers, `10` students, `4` batches, `10` enrollments (`9` active, `1` Dropped), `9` payments.
- **Active Uniqueness**: Partial unique index `idx_enrollments_active_unique` on `(student_id, batch_id) WHERE status <> 'Dropped'` (matches Salesforce `EnrollmentTrigger` behavior — allows re-enrollment after dropping).

## Q1: Students with Pending Fees (JOIN + GROUP BY + HAVING)
| student_id | full_name | course_code | batch_name | total_fee | amount_paid | pending_fee | due_date |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 9 | Vivaan Gupta | DAI-ENG-101 | DAI-ENG-Q1-Classroom | 32000.0 | 10000.0 | 22000.0 | 2027-01-20 |
| 8 | Ishita Joshi | CLD-AWS-101 | CLD-AWS-Q1-Online | 28000.0 | 12000.0 | 16000.0 | 2027-01-18 |
| 5 | Kabir Mehta | SF-PD1-201 | SF-PD1-Q1-Classroom | 25000.0 | 15000.0 | 10000.0 | 2027-01-15 |
| 2 | Diya Patel | SF-ADM-101 | SF-ADM-Q1-Online | 18000.0 | 9000.0 | 9000.0 | 2027-01-10 |
| 4 | Ananya Iyer | SF-ADM-101 | SF-ADM-Q1-Online | 18000.0 | 10000.0 | 8000.0 | 2027-01-12 |

**Result**: `5` active enrollments have pending balances (dropped enrollment #10 excluded).

## Q2: Revenue per Course Above 20,000 (GROUP BY + HAVING)
| course_code | course_name | active_enrollments | collected_revenue |
| --- | --- | --- | --- |
| SF-PD1-201 | Salesforce Platform Developer I | 3 | 65000.0 |
| SF-ADM-101 | Salesforce Admin & Flow Mastery | 4 | 55000.0 |

**Result**: `2` courses exceed collected revenue of `20,000.00`.

## Q3: Courses with Above-Average Active Enrollment (Subquery)
Average active enrollment across 4 courses = `(4 + 3 + 1 + 1) / 4 = 2.25`.

| course_code | course_name | active_enrollments |
| --- | --- | --- |
| SF-ADM-101 | Salesforce Admin & Flow Mastery | 4 |
| SF-PD1-201 | Salesforce Platform Developer I | 3 |

**Result**: `2` courses exceed average active enrollment.

## Q4: View Verification (`v_enrollment_summary`)
*(Note: Dropped enrollments report `balance_due = 0.0` so active receivables align with Q1.)*

| enrollment_id | student_name | course_code | batch_name | enrollment_status | total_fee | amount_paid | balance_due |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Aarav Sharma | SF-ADM-101 | SF-ADM-Q1-Online | Enrolled | 18000.0 | 18000.0 | 0.0 |
| 2 | Diya Patel | SF-ADM-101 | SF-ADM-Q1-Online | Enrolled | 18000.0 | 9000.0 | 9000.0 |
| 3 | Rohan Verma | SF-ADM-101 | SF-ADM-Q1-Online | Completed | 18000.0 | 18000.0 | 0.0 |
| 4 | Ananya Iyer | SF-ADM-101 | SF-ADM-Q1-Online | Enrolled | 18000.0 | 10000.0 | 8000.0 |
| 5 | Kabir Mehta | SF-PD1-201 | SF-PD1-Q1-Classroom | Enrolled | 25000.0 | 15000.0 | 10000.0 |
| 6 | Sneha Reddy | SF-PD1-201 | SF-PD1-Q1-Classroom | Enrolled | 25000.0 | 25000.0 | 0.0 |
| 7 | Arjun Nair | SF-PD1-201 | SF-PD1-Q1-Classroom | Completed | 25000.0 | 25000.0 | 0.0 |
| 8 | Ishita Joshi | CLD-AWS-101 | CLD-AWS-Q1-Online | Enrolled | 28000.0 | 12000.0 | 16000.0 |
| 9 | Vivaan Gupta | DAI-ENG-101 | DAI-ENG-Q1-Classroom | Enrolled | 32000.0 | 10000.0 | 22000.0 |
| 10 | Kavya Menon | DAI-ENG-101 | DAI-ENG-Q1-Classroom | Dropped | 32000.0 | 0 | 0.0 |

## Q5: Index Verification & Query Plan
- **Lookup Index**: `idx_enrollments_batch_student` on table `enrollments`
- **Partial Unique Index**: `idx_enrollments_active_unique` on table `enrollments` (`WHERE status <> 'Dropped'`)
- **EXPLAIN QUERY PLAN** (`WHERE batch_id = 1`): `SEARCH enrollments USING INDEX idx_enrollments_batch_student (batch_id=?)`
