# Screenshots & Visual Evidence Checklist

Directory: `docs/screenshots/`

## Summary Status
- **Live Browser UI Captures (Part A — `skillbridge-org`)**: **7 / 7** (`01`, `03`, `04`, `08`, `15`, `16`, `17`)
- **CLI/API-Verified Terminal Captures (Part A — Live `skillbridge-org`)**: **5 / 5** (`02`, `05`, `06`, `07`, `09`)
- **Automatically Captured (Part B — Terminal/Diagram PNGs)**: **5 / 5** (`10`–`14`)
- **Overall Captured**: **17 / 17 Complete**

---

## Part A — Salesforce Evidence (`skillbridge-org`)

| # | Filename | Status | Contents |
| --- | --- | --- | --- |
| 1 | [`01_sf_data_model_schema.png`](screenshots/01_sf_data_model_schema.png) | `[x] Captured (UI)` | Live **Schema Builder** showing all 6 custom objects and Master-Detail / Lookup relationship lines. |
| 2 | [`02_sf_students_data_load.png`](screenshots/02_sf_students_data_load.png) | `[x] Captured (CLI/API)` | Live `sf data query` & Bulk API v2 capture: `Student__c=55` (Job `750dM00001C6tC7QAJ`, `55/0`, `LF`, `116 ms`), counts, and Roll-Up `Total_Enrolled__c` (`2, 2, 2, 1`). |
| 3 | [`03_sf_batch_online_vs_classroom.png`](screenshots/03_sf_batch_online_vs_classroom.png) | `[x] Captured (UI)` | Side-by-side unclipped captures of **Online** (`SF-ADM-Q1-Online`) and **Classroom** (`SF-PD1-Q1-Classroom`) layouts with cleaned actions (`Edit`, `Clone`, `Delete`). |
| 4 | [`04_sf_validation_rules.png`](screenshots/04_sf_validation_rules.png) | `[x] Captured (UI)` | Side-by-side live captures of **both** validation rules: `End_Date_After_Start_Date` (`Batch__c`) and `Drop_Reason_Required_When_Dropped` (`Enrollment__c`). |
| 5 | [`05_sf_security_fls_trainer.png`](screenshots/05_sf_security_fls_trainer.png) | `[x] Captured (CLI/API)` | Live Role Hierarchy user assignments (`Admin`, `Counselor`+PSG, `Trainer`+PS) and FLS audit proving fee fields & `Payment__c` are hidden from Trainers. |
| 6 | [`06_sf_flows_active.png`](screenshots/06_sf_flows_active.png) | `[x] Captured (CLI/API)` | Live `FlowDefinitionView` proving all 3 Flows Active + live IDs for all 3 Reports (incl. `Enrollment_Payment_Joined`: `00OdM00000WbNEXUA3`), Dynamic Dashboard, and Home Page override. |
| 7 | [`07_sf_trigger_block_full_duplicate.png`](screenshots/07_sf_trigger_block_full_duplicate.png) | `[x] Captured (CLI/API)` | Live Apex test run `707dM000029qZ2R`: `EnrollmentTriggerTest` + `PaymentTriggerTest` (`8/8` methods / `10` incl. `@TestSetup` passed, `100%` triggers, `95%` handlers, **`95%` org-wide**). |
| 8 | [`08_sf_reports_and_dashboard.png`](screenshots/08_sf_reports_and_dashboard.png) | `[x] Captured (UI)` | Unclipped 2×2 grid — **all 4 panels match identically** (`8` active enrollments, Dropped excluded): **Summary**, **Matrix**, **Joined** (**Block 1 + Block 2 side-by-side**), and **Dynamic Dashboard** (`Viewing as Sakshi Sood`, **`₹192K / ₹117K / ₹75K`**). |
| 9 | [`09_sf_queries_verified.png`](screenshots/09_sf_queries_verified.png) | `[x] Captured (CLI/API)` | Live terminal outputs for all 5 scripts: Child-to-Parent SOQL, Parent-to-Child SOQL, Aggregate SOQL, SOSL, and GraphQL UI API. |
| 15 | [`15_sf_home_screen_flow.png`](screenshots/15_sf_home_screen_flow.png) | `[x] Captured (UI)` | **`SkillBridge Academy` Home Page** showing the **`Register and Enroll Student` Screen Flow** embedded directly on the app home screen. |
| 16 | [`16_sf_data_import_wizard.png`](screenshots/16_sf_data_import_wizard.png) | `[x] Captured (UI)` | **Data Import Wizard** completed Bulk Data Load Job **`750dM00001C7x2QQAR`** (`Upsert` by `Email__c`, `55` processed, `0` failed, zero duplicates). |
| 17 | [`17_sf_flows_live_proof.png`](screenshots/17_sf_flows_live_proof.png) | `[x] Captured (UI)` | Side-by-side live Flow proof: **Screen Flow confirmation (`ENR-00008`, `Confirmation_Sent__c = true`)** + **Time-Based Automations queue** (`8` queued `Enrollment_Payment_Reminder` 3-day scheduled jobs). |

---

## Part B — Database & Programming Captures
| # | Filename | Status | Contents |
| --- | --- | --- | --- |
| 10 | [`10_partb_er_diagram.png`](screenshots/10_partb_er_diagram.png) | `[x] Captured` | Updated 3NF ER diagram including `students.created_at`, partial unique index `PUK`, and clean label spacing. |
| 11 | [`11_partb_sql_queries.png`](screenshots/11_partb_sql_queries.png) | `[x] Captured` | Live SQLite output of Q1–Q5 including active-only `v_enrollment_summary` and `idx_enrollments_active_unique`. |
| 12 | [`12_partb_transaction_rollback.png`](screenshots/12_partb_transaction_rollback.png) | `[x] Captured` | Live rollback proof showing `enrollments: 10 → 10`, `payments: 9 → 9` (`0` orphaned rows). |
| 13 | [`13_partb_cli_crud.png`](screenshots/13_partb_cli_crud.png) | `[x] Captured` | Interactive CLI menu + Create/List/Delete cycle demonstrating polymorphic `Student` and `Trainer` summaries. |
| 14 | [`14_partb_tests_passed.png`](screenshots/14_partb_tests_passed.png) | `[x] Captured` | Automated `unittest` execution output: `11/11` passed (`OK`). |
