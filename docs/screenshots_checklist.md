# Screenshots & Visual Evidence Checklist

Directory: `docs/screenshots/`

## Summary Status
- **Live Browser UI Captures (Part A — `skillbridge-org`)**: **4 / 4** (`01`, `03`, `04`, `08`)
- **CLI/API-Verified Terminal Captures (Part A — Live `skillbridge-org`)**: **5 / 5** (`02`, `05`, `06`, `07`, `09`)
- **Automatically Captured (Part B — Terminal/Diagram PNGs)**: **5 / 5** (`10`–`14`)
- **Overall Captured**: **14 / 14 Complete**

---

## Part A — Salesforce Evidence (`skillbridge-org`)

| # | Filename | Status | Contents |
| --- | --- | --- | --- |
| 1 | [`01_sf_data_model_schema.png`](screenshots/01_sf_data_model_schema.png) | `[x] Captured (UI)` | Live **Schema Builder** capture showing all 6 custom objects (`Student__c`, `Course__c`, `Trainer__c`, `Batch__c`, `Enrollment__c`, `Payment__c`) and Master-Detail / Lookup relationship lines. |
| 2 | [`02_sf_students_data_load.png`](screenshots/02_sf_students_data_load.png) | `[x] Captured (CLI/API)` | Live `sf data query` & Bulk API v2 REST capture: `Student__c=55`, `Course__c=4`, `Trainer__c=3`, `Batch__c=4`, `Enrollment__c=8` (7 active, 1 Dropped), `Payment__c=7`, Roll-Up Summary `Total_Enrolled__c` (`2, 2, 2, 1`), and Job `750dM00001C6tC7QAJ` (`JobComplete`, `55/0`, `LF`, `116 ms`). |
| 3 | [`03_sf_batch_online_vs_classroom.png`](screenshots/03_sf_batch_online_vs_classroom.png) | `[x] Captured (UI)` | Side-by-side live Lightning captures comparing **Online** (`SF-ADM-Q1-Online`: Platform, Meeting URL, Recording Enabled) vs. **Classroom** (`SF-PD1-Q1-Classroom`: Campus Location, Room Lab-204, Seating Capacity) layouts. |
| 4 | [`04_sf_validation_rules.png`](screenshots/04_sf_validation_rules.png) | `[x] Captured (UI)` | Live validation rule error capture on `SF-ADM-Q1-Online`: setting `End Date` equal to `Start Date` triggers **`Batch End Date must be strictly after Start Date.`** |
| 5 | [`05_sf_security_fls_trainer.png`](screenshots/05_sf_security_fls_trainer.png) | `[x] Captured (CLI/API)` | Live `ObjectPermissions` (5 read-only, `Payment__c` absent) & `FieldPermissions` (36 read-only, zero edit) audit for `SkillBridge_Trainer_Access` (`0PSdM00000hTNV9WAO`) proving `Total_Fee__c`, `Amount_Paid__c`, `Balance_Due__c`, `Standard_Fee__c`, and `Payment__c` are hidden. |
| 6 | [`06_sf_flows_active.png`](screenshots/06_sf_flows_active.png) | `[x] Captured (CLI/API)` | Live `FlowDefinitionView` query proving all 3 Flows (`Enrollment_Confirmation_Email` v2, `Enrollment_Payment_Reminder` v2, `Register_And_Enroll_Student` v1) are **Active (`IsActive=true`)**. |
| 7 | [`07_sf_trigger_block_full_duplicate.png`](screenshots/07_sf_trigger_block_full_duplicate.png) | `[x] Captured (CLI/API)` | Live `sf apex run test` output (Run `707dM000029oX20`) showing `7/7` test methods (`8` incl. `@TestSetup`) **Passed** (`100%`), `EnrollmentTrigger: 100%`, `EnrollmentTriggerHandler: 95%`, **Org Wide Coverage: `95%`**, Total Time `3295 ms`. |
| 8 | [`08_sf_reports_and_dashboard.png`](screenshots/08_sf_reports_and_dashboard.png) | `[x] Captured (UI)` | 2×2 live capture combining **Summary** (`Enrollments_by_Batch_Summary`), **Matrix** (`Revenue_Matrix_Course_Status`), **Joined** (`Enrollment_Payment_Joined`, ID `00OdM00000WbNEXUA3`), and **Dynamic Dashboard** (`SkillBridge_Executive_Dashboard`, `Viewing as Sakshi Sood`). |
| 9 | [`09_sf_queries_verified.png`](screenshots/09_sf_queries_verified.png) | `[x] Captured (CLI/API)` | Live terminal outputs for all 5 scripts: Child-to-Parent SOQL (`7` active rows), Parent-to-Child SOQL (`4` batches), Aggregate SOQL (`4` course revenue rows), SOSL (`Cloud` → `1` course match), and GraphQL UI API (`totalCount: 7`, `errors: []`). |

---

## Part B — Database & Programming Captures
| # | Filename | Status | Contents |
| --- | --- | --- | --- |
| 10 | [`10_partb_er_diagram.png`](screenshots/10_partb_er_diagram.png) | `[x] Captured` | Rendered 3NF ER diagram matching `part_b/docs/er_diagram.md` (PK/FK/UK/CHECK, cardinalities, view, index). |
| 11 | [`11_partb_sql_queries.png`](screenshots/11_partb_sql_queries.png) | `[x] Captured` | Live SQLite output of Q1 (pending fees JOIN), Q2 (revenue `GROUP BY/HAVING`), Q3 (above-avg subquery), Q4 (view), Q5 (index + query plan). |
| 12 | [`12_partb_transaction_rollback.png`](screenshots/12_partb_transaction_rollback.png) | `[x] Captured` | Live rollback proof showing `enrollments: 10 → 10`, `payments: 9 → 9` (`0` orphaned rows). |
| 13 | [`13_partb_cli_crud.png`](screenshots/13_partb_cli_crud.png) | `[x] Captured` | Interactive CLI menu + Create/List/Delete cycle demonstrating polymorphic `Student` and `Trainer` summaries. |
| 14 | [`14_partb_tests_passed.png`](screenshots/14_partb_tests_passed.png) | `[x] Captured` | Automated `unittest` execution output: `Ran 10 tests in 0.619s — OK`. |
