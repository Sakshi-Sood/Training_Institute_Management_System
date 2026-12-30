# SkillBridge Academy — 3–5 Minute Demo Script

## Minute 0:00 – 0:30 | Scenario Intro
- Open `README.md` briefly.
- Explain the business problem: spreadsheet tracking caused duplicate enrollments, overbooked batches, and missed fee follow-ups.
- Outline the solution: **Part A (Salesforce App)**, **Part B (3NF SQLite + Python OOP CLI)**, **Part C (AI-Assisted ADLC)**.

## Minute 0:30 – 2:30 | Part A: Salesforce Demo (`skillbridge-org`)
1. **App & Data Model** (`SkillBridge Academy`):
   - Open **Students** tab → show **56** synthetic records: **55** loaded from `data/students_50.csv` (re-verified with Data Import Wizard) + **1** Screen Flow test record.
   - Show **Schema Builder** briefly (6 custom objects, `Enrollment__c` Master-Detail junction, Lookup to `Course__c` / `Trainer__c` / `Enrollment__c`, Roll-Up `Total_Enrolled__c`).
2. **Record Types & Layouts**:
   - Open **`SF-ADM-Q1-Online`** (Online Delivery Details: Platform, Meeting URL, Recording Enabled).
   - Open **`SF-PD1-Q1-Classroom`** (Classroom Facility Details: Campus Location, Room Number, Seating Capacity).
3. **Validation Rules & Apex Trigger**:
   - Attempt saving a `Batch__c` with `End_Date__c <= Start_Date__c` → blocked by validation rule.
   - Attempt marking an `Enrollment__c` as `Dropped` without `Drop_Reason__c` → blocked by validation rule.
   - Attempt creating a duplicate `(Student__c, Batch__c)` Enrollment → blocked by `EnrollmentTrigger`.
   - Note: `EnrollmentTriggerTest`, `PaymentTriggerTest` and `SecurityAccessTest` pass **`10/10` methods (`12` incl. 2 `@TestSetup`, `100%`)** with **`95%`** org-wide coverage (`100%` on both triggers).
4. **Security (FLS)**:
   - Open **Setup → Permission Sets → SkillBridge Trainer Access** → show all fee fields (`Total_Fee__c`, `Amount_Paid__c`, `Balance_Due__c`, `Standard_Fee__c`) and `Payment__c` are hidden from Trainers.
5. **Flows & Analytics**:
   - Open **Setup → Flows** → point out all 3 Active flows (Confirmation Email, 3-Day Payment Reminder scheduled path, Register & Enroll Screen Flow).
   - Open **SkillBridge Academy Home** → show **`Register and Enroll Student`** Screen Flow ready in one click (live test `ENR-00008` proved `Confirmation_Sent__c = true` and queued `Enrollment_Payment_Reminder` in **Setup → Time-Based Automations**).
   - Open **SkillBridge Executive Dashboard** (`LoggedInUser` Dynamic Dashboard, `₹192K / ₹117K / ₹75K` active-only across 8 active enrollments) + Summary, Matrix, and filtered Joined Report (`00OdM00000WbNEXUA3`, `Status != Dropped`).
   - Mention assigned Role Hierarchy users (`Admin`, `Riya Counselor` w/ `SkillBridge_Counselor_Group`, `Arjun Trainer` w/ `SkillBridge_Trainer_Access`) and `PaymentTrigger` syncing `Amount_Paid__c`.

## Minute 2:30 – 4:00 | Part B: Database & Python OOP CLI Demo
1. **ER Diagram & 3NF**:
   - Show [`docs/screenshots/10_partb_er_diagram.png`](screenshots/10_partb_er_diagram.png) and `part_b/docs/er_diagram.md` (1NF → 2NF → 3NF).
2. **Interactive CLI**:
   ```powershell
   python -m part_b.app.main
   ```
   - Press **`1`**: polymorphic directory listing (`Student` & `Trainer` overriding `get_summary()` and implementing `Reportable` ABC).
   - Press **`11`**: run SQL analytics live (pending fees JOIN, revenue `GROUP BY / HAVING > 20,000`, above-average enrollment subquery).
   - Press **`10`**: simulate payment gateway failure → show **rollback with `0` orphaned rows** (`enrollments: 10 → 10`, `payments: 9 → 9`).
3. **Automated Tests**:
   ```powershell
   python -m unittest discover -s part_b/tests -v
   ```
   - Highlight **11 / 11 tests passing in < 1 second**.

## Minute 4:00 – 4:30 | Part C: AI-Assisted ADLC Wrap-Up
- Open [`docs/part_c_ai_adlc.md`](part_c_ai_adlc.md).
- Claude Code example 1: `FOR UPDATE` batch lock that prevents two users taking the last seat.
- Claude Code example 2: role access tests that failed first, then the fixes that made them pass.
- Walk through the six ADLC stages.
