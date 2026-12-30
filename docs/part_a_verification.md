# Part A: Salesforce Verification & Manual Steps

- **Target Org**: `skillbridge-org` (`sakshisood004@playful-raccoon-om3wsw.com`, Org Id: `00DdM00001CxqXvUAJ`, Status: `Connected`)
- **API Version**: Project metadata & GraphQL endpoint `62.0` (Org runtime API `68.0`)
- **Last Live Verification**: `2026-12-30` (read-only CLI/API audit + live `EnrollmentTriggerTest` run)
- **Status**: **100% Complete.** Core metadata, assigned role hierarchy & FLS, all 3 active flows (Screen Flow on Home Page, live `Confirmation_Sent__c = true`, 8 queued 3-day reminders in Time-Based Automations), `EnrollmentTrigger` + `PaymentTrigger` (`95%` coverage), Data Import Wizard `Upsert` (`55/0`, zero duplicates), active-only Summary/Matrix/Joined reports, Dynamic Dashboard (`₹192K / ₹117K / ₹75K`), Email Deliverability (`All email`), and all **17 / 17** screenshots verified live.

---

## 1. Deployed Metadata Summary
| Category | Deployed Components |
| --- | --- |
| **App & Tabs** | `SkillBridge_Academy` Lightning App + 6 custom tabs (`Student__c`, `Course__c`, `Trainer__c`, `Batch__c`, `Enrollment__c`, `Payment__c`) |
| **Custom Objects** | `Student__c` (Private), `Course__c` (Read), `Trainer__c` (Read), `Batch__c` (Read), `Enrollment__c` (ControlledByParent junction), `Payment__c` (Private) |
| **Relationships & Roll-Up** | Master-Detail: `Enrollment__c.Batch__c` (primary), `Enrollment__c.Student__c` (secondary). Lookups: `Batch__c.Course__c`, `Batch__c.Trainer__c`, `Trainer__c.User__c`, `Payment__c.Enrollment__c`. Roll-Up Summary: `Batch__c.Total_Enrolled__c` (count of `Enrollment__c` where `Status__c != 'Dropped'`). |
| **Formula Fields** | `Enrollment__c.Balance_Due__c`, `Enrollment__c.Course_Name__c` (cross-object `Batch__r.Course__r.Name`), `Batch__c.Batch_Duration__c`, `Batch__c.Available_Seats__c` |
| **Validation Rules** | `Batch__c.End_Date_After_Start_Date`, `Enrollment__c.Drop_Reason_Required_When_Dropped` |
| **Record Types & Layouts** | `Batch__c.Online` -> `Batch-Online Layout`; `Batch__c.Classroom` -> `Batch-Classroom Layout`; default layouts for all 6 objects; `Admin.profile-meta.xml` delta assignments |
| **Security** | Roles: `SkillBridge_Admin` → `SkillBridge_Counselor` → `SkillBridge_Trainer` (assigned live to Admin, `Riya Counselor`, and `Arjun Trainer`). Permission Sets: `SkillBridge_Counselor_Access`, `SkillBridge_Trainer_Access` (`0PSdM00000hTNV9WAO`, assigned to `Arjun Trainer`), `SkillBridge_Enrollment_Ops`. Permission Set Group: `SkillBridge_Counselor_Group` (`Status: Updated`, assigned to `Riya Counselor`). |
| **Flows & Home Page** | `Enrollment_Confirmation_Email` (v2, `301dM00004PfZB3QAN`), `Enrollment_Payment_Reminder` (v2, `301dM00004PfZB4QAN`), `Register_And_Enroll_Student` (v2: rolls back the new Student if enrollment fails) — embedded live on `SkillBridge_Academy_Home` FlexiPage. |
| **Apex** | `EnrollmentTrigger` + `EnrollmentTriggerHandler` + `EnrollmentTriggerTest`; `PaymentTrigger` + `PaymentTriggerHandler` (syncs `Enrollment__c.Amount_Paid__c` on insert/update/delete/undelete) + `PaymentTriggerTest`. |
| **Reports & Dashboard** | Folder `SkillBridge Reports`: `Enrollments_by_Batch_Summary` (`00OdM00000Wb7L3UAJ`, `Summary`, active-only filter), `Revenue_Matrix_Course_Status` (`00OdM00000Wb7L4UAJ`, `Matrix`, active-only filter), & `Enrollment_Payment_Joined` (`00OdM00000WbNEXUA3`, `MultiBlock`). Folder `SkillBridge Dashboards`: `SkillBridge_Executive_Dashboard` (`01ZdM00000CZVDJUA5`, `Type: LoggedInUser`, `₹174K / ₹117K / ₹57K`). |

---

## 2. Security & FLS Live Verification (`SkillBridge_Trainer_Access`)
- **Role access**: Trainer has View All on `Student__c` for rosters; Counselors get edit access to Students through the `Students_To_Counselors` sharing rule; both Enrollment master-detail fields need only read access on the parent; Standard Platform User has the Online and Classroom layouts.
- **Permission Set**: `SkillBridge_Trainer_Access` (`0PSdM00000hTNV9WAO`)
- **ObjectPermissions** (`totalSize: 5`, all Read-only — `Create/Edit/Delete/ViewAll/ModifyAll = false`):
  - `Batch__c`, `Course__c`, `Enrollment__c`, `Student__c`, `Trainer__c`
  - **`Payment__c`**: **ABSENT (NO object permission)**
- **FieldPermissions** (`totalSize: 36`, all `PermissionsRead = true`, `PermissionsEdit = false`):
  - `Batch__c`: `12`, `Course__c`: `5`, `Enrollment__c`: `6`, `Student__c`: `7`, `Trainer__c`: `6`
  - **Sensitive fee fields confirmed ABSENT (NOT readable)**:
    - `Enrollment__c.Total_Fee__c`
    - `Enrollment__c.Amount_Paid__c`
    - `Enrollment__c.Balance_Due__c`
    - `Course__c.Standard_Fee__c`
- **Permission Set Group**: `SkillBridge_Counselor_Group` -> `Status: Updated`
- **Evidence**: [`docs/screenshots/05_sf_security_fls_trainer.png`](screenshots/05_sf_security_fls_trainer.png) (CLI/API verified)

---

- **Flow access**: `SkillBridge_Enrollment_Ops` (in the Counselor group) grants Run Flows.

## 3. Apex Test Execution Summary
> **Current run `707dM000029r87L`**: `10/10` methods (`12` incl. 2 `@TestSetup`) passed, `95%` org-wide, including the two `SecurityAccessTest` role tests. The details below are from the earlier run shown in screenshot 07.
- **Latest Live Verification Run ID**: `707dM000029qZ2R` *(prior runs: `707dM000029oX20`, `707dM000029nOtl`)*
- **Tests Run**: `8` test methods (`10` incl. 2 `@TestSetup` methods)
- **Passed / Failed / Skipped**: **`8 / 0 / 0` (100% Pass Rate)**
- **Execution Timings (`707dM000029qZ2R`)**: Setup `1269 ms` | Execution `3102 ms` | Total `4371 ms`
- **Individual Test Runtimes**:
  - `PaymentTriggerTest.testInsertUpdateDeleteUndeleteSync`: Pass (`1212 ms`)
  - `EnrollmentTriggerTest.testBlockDuplicateAgainstExisting`: Pass (`245 ms`)
  - `EnrollmentTriggerTest.testBlockDuplicatesWithinBulkInsertAndOverflow`: Pass (`260 ms`)
  - `EnrollmentTriggerTest.testBlockWhenBatchIsFull`: Pass (`196 ms`)
  - `EnrollmentTriggerTest.testBulkInsert25ValidEnrollments`: Pass (`408 ms`)
  - `EnrollmentTriggerTest.testPositiveEnrollmentAndRollup`: Pass (`135 ms`)
  - `EnrollmentTriggerTest.testUpdateReactivationAndDuplicateBlock`: Pass (`490 ms`)
  - `EnrollmentTriggerTest.testValidationRules`: Pass (`156 ms`)
- **Code Coverage**:
  - `EnrollmentTrigger`: **`100%`** | `EnrollmentTriggerHandler`: **`95%`** (uncovered: `21,31,93,99` after the batch-lock change; re-run `707dM000029qi3U` passed)
  - `PaymentTrigger`: **`100%`** | `PaymentTriggerHandler`: **`95%`** (uncovered: `10`)
  - **Org Wide Coverage**: **`95%`**
- **Evidence**: [`docs/screenshots/07_sf_trigger_block_full_duplicate.png`](screenshots/07_sf_trigger_block_full_duplicate.png) (CLI verified)

---

## 4. Data Load & Query Verification Results
> Counts below are a snapshot taken **before** the live Screen Flow test. That test added 1 Student and 1 Enrollment (`ENR-00008`, `SF-ADM-Q1-Online`), so the org now holds 56 students and 9 enrollments (8 active).
- **Bulk Import (`data/students_50.csv`)**: Job ID `750dM00001C6tC7QAJ` (`V2Ingest`, `insert` on `Student__c`, `lineEnding: LF`, `state: JobComplete`, `totalProcessingTime: 116 ms`, `apiActiveProcessingTime: 51 ms`) — **`55 / 55` processed, `0` failed**.
- **Live SOQL Record Counts**:
  - `Student__c`: **`55`**
  - `Course__c`: **`4`**
  - `Trainer__c`: **`3`**
  - `Batch__c`: **`4`** (2 Online, 2 Classroom)
  - `Enrollment__c`: **`8`** total (**`7`** active, **`1`** Dropped)
  - `Payment__c`: **`7`**
- **Roll-Up Summary Verification (`Batch__c.Total_Enrolled__c`, excl. Dropped)**:
  - `SF-ADM-Q1-Online` (Online): Max `25` | Enrolled `2` | Avail `23` | Duration `42d`
  - `SF-PD1-Q1-Classroom` (Classroom): Max `20` | Enrolled `2` | Avail `18` | Duration `56d`
  - `CLD-AWS-Q1-Online` (Online): Max `20` | Enrolled `2` | Avail `18` | Duration `56d`
  - `DAI-ENG-Q1-Classroom` (Classroom): Max `15` | Enrolled `1` | Avail `14` | Duration `70d`
- **All 5 Query Scripts Verified Live** ([`docs/screenshots/09_sf_queries_verified.png`](screenshots/09_sf_queries_verified.png)):
  - Child-to-Parent SOQL (`scripts/soql/relationship_queries.soql`): **`7`** active enrollments returned (`ENR-00000`–`ENR-00006`) with `Student__r`, `Batch__r`, `Course__r`, and `Trainer__r`.
  - Parent-to-Child SOQL (`scripts/soql/parent_to_child_query.soql`): **`4`** batches returned with nested `Enrollments__r` counts `2, 2, 2, 1` matching `Total_Enrolled__c`.
  - Aggregate SOQL (`scripts/soql/aggregate_query.soql`): **`4`** course revenue rows:
    - `AWS Cloud Architect Essentials`: `2` enrollments | Billed `INR 56,000` | Collected `INR 38,000` | Pending `INR 18,000`
    - `Salesforce Platform Developer I`: `2` enrollments | Billed `INR 50,000` | Collected `INR 40,000` | Pending `INR 10,000`
    - `Salesforce Admin & Flow Mastery`: `2` enrollments | Billed `INR 36,000` | Collected `INR 27,000` | Pending `INR 9,000`
    - `Data Engineering & AI Foundations`: `1` enrollment | Billed `INR 32,000` | Collected `INR 12,000` | Pending `INR 20,000`
  - SOSL Search (`scripts/apex/sosl_search.apex`): `"Cloud"` → Students: `0`, Courses: **`1`** (`AWS Cloud Architect Essentials`, `CLD-AWS-101`), Trainers: `0`.
  - GraphQL UI API (`scripts/soql/graphql_uiapi_query.graphql`, `POST /services/data/v62.0/graphql`): **`totalCount: 7`**, **`errors: []`**.
- **Evidence**: [`docs/screenshots/02_sf_students_data_load.png`](screenshots/02_sf_students_data_load.png) & [`docs/screenshots/09_sf_queries_verified.png`](screenshots/09_sf_queries_verified.png) (CLI/API verified)

---

## 5. UI Verification Status (All Completed)
1. **Joined Report Filtered & Verified in Report Builder**:
   - **Name**: `Enrollment & Batch Capacity (Joined)` (`Enrollment_Payment_Joined`, `MultiBlock`, ID `00OdM00000WbNEXUA3`, Folder `SkillBridge Reports`).
   - Added Block 1 filter **`Status != Dropped`** (excludes `ENR-00007`).
   - All 3 reports (`Summary`, `Matrix`, `Joined`) & Dynamic Dashboard match identically across **`8` active enrollments**: **`₹1,92,000.00` Billed / `₹1,17,000.00` Collected / `₹75,000.00` Pending** (original 7 active `₹1,74,000 / ₹1,17,000 / ₹57,000` + live Screen Flow test `ENR-00008` `₹18,000 / ₹0 / ₹18,000`).
2. **Email Deliverability & Live Flow Proofs**:
   - **Setup → Email → Deliverability**: confirmed **`All email`**.
   - **Screen Flow (`Register_And_Enroll_Student`) & Confirmation Email (`Enrollment_Confirmation_Email`)**: submitted live test **`Sakshi Email Verify`** (a test inbox, `Due_Date__c = 2027-01-05`) on `SkillBridge Academy` Home Page → created `a04dM000006snzZQAQ` / **`ENR-00008`** (`a02dM00000kzR5dQAE`) and verified **`Confirmation_Sent__c = true`** (proving email dispatch succeeded without hitting the fault path). *(Check a test inbox inbox for message arrival confirmation.)*
   - **Scheduled 3-Day Payment Reminder (`Enrollment_Payment_Reminder`)**: verified live in **Setup → Environments → Monitoring → Time-Based Automations** — all **`8`** active enrollments (`ENR-00000`–`ENR-00006` + `ENR-00008`, excluding Dropped `ENR-00007`) have queued `Flow Scheduled Path` jobs (`ENR-00008` scheduled **`02/01/2027, 12:00 am`**, exactly 3 days before `Due_Date__c`).
   - *Note*: Historical seeded enrollments `ENR-00000`–`ENR-00007` still show `Confirmation_Sent__c = false` because they used fictional `@example.com` addresses seeded prior to the live inbox test.
3. **Data Import Wizard Executed (Zero Duplicates)**:
   - Re-ran `data/students_50.csv` via **Setup → Data Import Wizard** (`Custom objects → Students → Add new and update existing records → Match by Email (Email__c)`).
   - **Job ID**: **`750dM00001C7x2QQAR`** (Batch `751dM00000yeQit`) — **`Completed` (`100%`), `55` processed, `0` failed**, `8/8` fields mapped. Total `Student__c` in org = **`56`** (`55` CSV + `1` live test `Sakshi Email Verify`, zero duplicates).
4. **All 17 / 17 Screenshots Captured** (see [`docs/screenshots_checklist.md`](screenshots_checklist.md)):
   - [`01_sf_data_model_schema.png`](screenshots/01_sf_data_model_schema.png), [`03_sf_batch_online_vs_classroom.png`](screenshots/03_sf_batch_online_vs_classroom.png), [`04_sf_validation_rules.png`](screenshots/04_sf_validation_rules.png), [`08_sf_reports_and_dashboard.png`](screenshots/08_sf_reports_and_dashboard.png) (`₹192K / ₹117K / ₹75K` across all 4 panels), [`15_sf_home_screen_flow.png`](screenshots/15_sf_home_screen_flow.png) (embedded on Home Page — completed), [`16_sf_data_import_wizard.png`](screenshots/16_sf_data_import_wizard.png) (Wizard `55/0`), [`17_sf_flows_live_proof.png`](screenshots/17_sf_flows_live_proof.png) (Screen Flow confirmation + 8 queued 3-day reminders).
5. **Dynamic Dashboard Verified**:
   - Confirmed **`Viewing as Sakshi Sood`** (`LoggedInUser` Dynamic Dashboard), live KPIs **`₹192K` Billed / `₹117K` Collected / `₹75K` Pending**.
