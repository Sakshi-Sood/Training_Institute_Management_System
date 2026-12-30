# Screenshots & Visual Evidence Checklist

Directory: `docs/screenshots/`

## Summary Status
- **CLI/API-Verified Terminal Captures (Part A — Live `skillbridge-org`)**: **5 / 5** (`02`, `05`, `06`, `07`, `09`)
- **Manual Browser UI Captures Needed (Part A — Salesforce UI)**: **4 / 4** (`01`, `03`, `04`, `08`)
- **Automatically Captured (Part B — Terminal/Diagram PNGs)**: **5 / 5** (`10`–`14`)
- **Overall Captured**: **10 / 14** (`4` browser-only UI captures pending)

---

## Part A — Salesforce Evidence (`skillbridge-org`)
Sign in to **`skillbridge-org`** (`sakshisood004@playful-raccoon-om3wsw.com`) to capture the remaining **4 browser-only UI screenshots** (`01`, `03`, `04`, `08`). Items `02`, `05`, `06`, `07`, and `09` are **authentic CLI/API-verified dark-mode terminal captures** generated directly from live `sf` CLI / REST API outputs against `skillbridge-org` (not fabricated UI screenshots).

| # | Filename | Status | Contents / Where to Capture |
| --- | --- | --- | --- |
| 1 | `01_sf_data_model_schema.png` | `[ ] Pending (UI)` | **Setup → Schema Builder**: select `Student__c`, `Course__c`, `Trainer__c`, `Batch__c`, `Enrollment__c`, `Payment__c` showing Master-Detail & Lookup lines. |
| 2 | [`02_sf_students_data_load.png`](screenshots/02_sf_students_data_load.png) | `[x] Captured (CLI/API)` | Live `sf data query` & Bulk API v2 REST capture: `Student__c=55`, `Course__c=4`, `Trainer__c=3`, `Batch__c=4`, `Enrollment__c=8` (7 active, 1 Dropped), `Payment__c=7`, Roll-Up Summary `Total_Enrolled__c` (`2, 2, 2, 1`), and Job `750dM00001C6tC7QAJ` (`JobComplete`, `55/0`, `LF`, `116 ms`). *(Optional UI replacement: SkillBridge Academy → Students → All.)* |
| 3 | `03_sf_batch_online_vs_classroom.png` | `[ ] Pending (UI)` | Open `SF-ADM-Q1-Online` (Online layout: Platform, Meeting URL) and `SF-PD1-Q1-Classroom` (Classroom layout: Campus, Room, Seating). |
| 4 | `04_sf_validation_rules.png` | `[ ] Pending (UI)` | Try saving a Batch with `End Date <= Start Date` OR setting an Enrollment Status to `Dropped` with blank `Drop Reason`. |
| 5 | [`05_sf_security_fls_trainer.png`](screenshots/05_sf_security_fls_trainer.png) | `[x] Captured (CLI/API)` | Live `ObjectPermissions` (5 read-only, `Payment__c` absent) & `FieldPermissions` (36 read-only, zero edit) audit for `SkillBridge_Trainer_Access` (`0PSdM00000hTNV9WAO`) proving `Total_Fee__c`, `Amount_Paid__c`, `Balance_Due__c`, `Standard_Fee__c`, and `Payment__c` are hidden. |
| 6 | [`06_sf_flows_active.png`](screenshots/06_sf_flows_active.png) | `[x] Captured (CLI/API)` | Live `FlowDefinitionView` query proving all 3 Flows (`Enrollment_Confirmation_Email` v2, `Enrollment_Payment_Reminder` v2, `Register_And_Enroll_Student` v1) are **Active (`IsActive=true`)**, plus Reports/Dashboards check confirming `Enrollment_Payment_Joined` is still pending UI creation. |
| 7 | [`07_sf_trigger_block_full_duplicate.png`](screenshots/07_sf_trigger_block_full_duplicate.png) | `[x] Captured (CLI/API)` | Live `sf apex run test` output (Run `707dM000029oX20`) showing `7/7` test methods (`8` incl. `@TestSetup`) **Passed** (`100%`), `EnrollmentTrigger: 100%`, `EnrollmentTriggerHandler: 95%`, **Org Wide Coverage: `95%`**, Total Time `3295 ms`. |
| 8 | `08_sf_reports_and_dashboard.png` | `[ ] Pending (UI)` | Capture **SkillBridge Reports** (`Summary`, `Matrix`, and manually created `Joined` report) plus **SkillBridge Executive Dashboard** (`LoggedInUser` Dynamic Dashboard). |
| 9 | [`09_sf_queries_verified.png`](screenshots/09_sf_queries_verified.png) | `[x] Captured (CLI/API)` | Live terminal outputs for all 5 scripts: Child-to-Parent SOQL (`7` active rows), Parent-to-Child SOQL (`4` batches), Aggregate SOQL (`4` course revenue rows), SOSL (`Cloud` → `1` course match), and GraphQL UI API (`totalCount: 7`, `errors: []`). |

---

## Part B — Database & Programming Captures (Already Generated)
| # | Filename | Status | Contents |
| --- | --- | --- | --- |
| 10 | [`10_partb_er_diagram.png`](screenshots/10_partb_er_diagram.png) | `[x] Captured` | Rendered 3NF ER diagram matching `part_b/docs/er_diagram.md` (PK/FK/UK/CHECK, cardinalities, view, index). |
| 11 | [`11_partb_sql_queries.png`](screenshots/11_partb_sql_queries.png) | `[x] Captured` | Live SQLite output of Q1 (pending fees JOIN), Q2 (revenue `GROUP BY/HAVING`), Q3 (above-avg subquery), Q4 (view), Q5 (index + query plan). |
| 12 | [`12_partb_transaction_rollback.png`](screenshots/12_partb_transaction_rollback.png) | `[x] Captured` | Live rollback proof showing `enrollments: 10 → 10`, `payments: 9 → 9` (`0` orphaned rows). |
| 13 | [`13_partb_cli_crud.png`](screenshots/13_partb_cli_crud.png) | `[x] Captured` | Interactive CLI menu + Create/List/Delete cycle demonstrating polymorphic `Student` and `Trainer` summaries. |
| 14 | [`14_partb_tests_passed.png`](screenshots/14_partb_tests_passed.png) | `[x] Captured` | Automated `unittest` execution output: `Ran 10 tests in 0.619s — OK`. |
