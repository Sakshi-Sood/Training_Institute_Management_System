# SkillBridge Academy — ER Diagram & 3NF Normalization

## 1. Entity-Relationship Diagram (Mermaid)

```mermaid
erDiagram
    STUDENTS {
        int student_id PK
        text full_name
        text email UK
        text phone
        text city
        text date_of_birth
        text education_level
        text status
        text created_at
    }

    COURSES {
        int course_id PK
        text course_code UK
        text course_name
        text category
        int duration_weeks
        real standard_fee
        int is_active
    }

    TRAINERS {
        int trainer_id PK
        text full_name
        text email UK
        text phone
        text specialization
        int experience_years
        int is_active
    }

    BATCHES {
        int batch_id PK
        text batch_name UK
        int course_id FK
        int trainer_id FK
        text delivery_mode
        text start_date
        text end_date
        int max_capacity
        text platform_or_room
        text status
    }

    ENROLLMENTS {
        int enrollment_id PK
        int student_id FK
        int batch_id FK
        text enrollment_date
        text status
        text drop_reason
        real total_fee
        text due_date
    }

    PAYMENTS {
        int payment_id PK
        int enrollment_id FK
        real amount
        text payment_date
        text payment_method
        text status
        text transaction_ref UK
    }

    COURSES ||--o{ BATCHES : "scheduled as"
    TRAINERS ||--o{ BATCHES : "teaches"
    STUDENTS ||--o{ ENROLLMENTS : "registers via"
    BATCHES ||--o{ ENROLLMENTS : "contains"
    ENROLLMENTS ||--o{ PAYMENTS : "paid through"
```

### Cardinality Summary
| Relationship | Type | Business Rule |
| --- | --- | --- |
| `courses` → `batches` | `1 : N` | A course can run in many batches; each batch delivers exactly one course (`ON DELETE RESTRICT`). |
| `trainers` → `batches` | `1 : N` | A trainer can teach many batches; a batch optionally has one assigned trainer (`ON DELETE SET NULL`). |
| `students` ↔ `batches` | `M : N` via `enrollments` | Resolved by the `enrollments` junction table with a partial unique index `idx_enrollments_active_unique` on `(student_id, batch_id) WHERE status <> 'Dropped'` (prevents duplicate active enrollments while allowing re-enrollment after dropping). |
| `enrollments` → `payments` | `1 : N` | An enrollment supports multiple partial/installment payments (`ON DELETE RESTRICT`). |

---

## 2. Normalization Walkthrough (UNF → 1NF → 2NF → 3NF)

### Unnormalized Form (UNF) — Original Spreadsheet Model
SkillBridge originally tracked everything in one flat spreadsheet:

| StudentName | Email | City | CourseCode | CourseName | StandardFee | TrainerName | TrainerEmail | BatchName | Dates | Mode | Payments (CSV) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Aarav Sharma | aarav@... | Bengaluru | SF-ADM-101 | SF Admin | 18000 | Ananya Rao | ananya@... | SF-ADM-Q1 | Jan–Feb | Online | `10000 (UPI), 8000 (Card)` |

**Anomalies in UNF:**
- **Repeating groups**: multiple payments stuffed into a single cell.
- **Update anomaly**: renaming a course or trainer email requires editing every student row.
- **Insertion anomaly**: cannot store a new course/trainer until at least one student enrolls.
- **Deletion anomaly**: deleting the last enrollment loses course/batch/trainer details.

---

### First Normal Form (1NF) — Atomic Values & No Repeating Groups
- Every column holds a single atomic value (split `Dates` into `start_date` and `end_date`; split comma-separated payments into separate rows).
- Defined explicit Primary Keys (`student_id`, `payment_id`, etc.).

**Remaining issue in 1NF:** Composite key `(student_id, batch_id, payment_id)` causes repeated course, trainer, student, and batch attributes on every row.

---

### Second Normal Form (2NF) — Remove Partial Dependencies
Every non-key attribute must depend on the **entire** primary key, not part of it:
- Moved student profile attributes (`full_name`, `email`, `phone`, `city`, `date_of_birth`, `education_level`) to **`students`** (depend only on `student_id`).
- Moved batch attributes (`batch_name`, `delivery_mode`, `start_date`, `end_date`, `max_capacity`, `status`) to **`batches`** (depend only on `batch_id`).
- Moved payment attributes (`amount`, `payment_date`, `payment_method`, `status`, `transaction_ref`) to **`payments`** (depend only on `payment_id`, referencing `enrollment_id`).
- Kept **`enrollments`** containing only enrollment-specific facts (`student_id`, `batch_id`, `enrollment_date`, `status`, `drop_reason`, `total_fee`, `due_date`).

**Remaining issue in 2NF:** Inside `batches`, `course_name`, `category`, `standard_fee`, and `duration_weeks` depend on `course_id` (not `batch_id`), and `trainer_name`, `trainer_email`, `specialization` depend on `trainer_id` (not `batch_id`).

---

### Third Normal Form (3NF) — Remove Transitive Dependencies
Every non-key attribute must depend **directly** on the primary key (*"the key, the whole key, and nothing but the key"*):
- Extracted **`courses`** (`course_id` → `course_code`, `course_name`, `category`, `duration_weeks`, `standard_fee`). `batches` keeps only the foreign key `course_id`.
- Extracted **`trainers`** (`trainer_id` → `full_name`, `email`, `phone`, `specialization`, `experience_years`). `batches` keeps only the foreign key `trainer_id`.
- **Derived values are NOT stored**: `amount_paid`, `balance_due`, and `total_enrolled` are computed dynamically via SQL views (`v_enrollment_summary`) and aggregate queries, eliminating stale balance anomalies.
- **Historical fee preservation**: `enrollments.total_fee` stores the agreed fee at enrollment time (which can include discounts/scholarships independent of future changes to `courses.standard_fee`), so it is a direct attribute of the enrollment, **not** a transitive dependency.

All 6 tables (`students`, `courses`, `trainers`, `batches`, `enrollments`, `payments`) satisfy **3NF**.
