# SkillBridge Academy — Test Cases & Results

## Part A: Salesforce (`skillbridge-org`)
- **Org**: `sakshisood004@playful-raccoon-om3wsw.com` (Org Id: `00DdM00001CxqXvUAJ`)
- **Apex Test Run ID**: `707dM000029sRA6` — **`10 / 10` methods (`12` incl. 2 `@TestSetup`) Passed (`100%`)**, `0` Failed
- **Code Coverage**: `EnrollmentTrigger`: **`100%`** | `EnrollmentTriggerHandler`: **`95%`** | `PaymentTrigger`: **`100%`** | `PaymentTriggerHandler`: **`95%`** | **Org-Wide**: **`95%`**

| ID | Test Scenario | Verification Method | Expected Result | Actual Result | Status |
| --- | --- | --- | --- | --- | --- |
| SF-01 | Positive enrollment + roll-up & formulas | `EnrollmentTriggerTest.testPositiveEnrollmentAndRollup` | `Total_Enrolled__c=1`, `Available_Seats__c=1`, `Batch_Duration__c=56`, `Balance_Due__c=15000`, `Course_Name__c` populated | Matched all assertions | **PASS** |
| SF-02 | Block enrollment when batch is full | `EnrollmentTriggerTest.testBlockWhenBatchIsFull` | 3rd enrollment in capacity-2 batch blocked with `"full"` error | Blocked cleanly | **PASS** |
| SF-03 | Block duplicate against existing record | `EnrollmentTriggerTest.testBlockDuplicateAgainstExisting` | Same Student+Batch rejected with `"Duplicate"` error | Blocked cleanly | **PASS** |
| SF-04 | Bulk insert mixed valid + duplicate + overflow | `EnrollmentTriggerTest.testBlockDuplicatesWithinBulkInsertAndOverflow` | `[0]` pass, `[1]` dup fail, `[2]` pass, `[3]` full fail | Matched all 4 results | **PASS** |
| SF-05 | Bulk insert 25 valid enrollments | `EnrollmentTriggerTest.testBulkInsert25ValidEnrollments` | All 25 succeed; `Total_Enrolled__c = 25` | 25/25 succeeded | **PASS** |
| SF-06 | Update: fee edit, drop/refill, reactivation blocks | `EnrollmentTriggerTest.testUpdateReactivationAndDuplicateBlock` | Fee edit allowed; dropped frees seat; reactivating into full batch or active duplicate blocked | Passed all assertions | **PASS** |
| SF-07 | Validation rules (`End_Date`, `Drop_Reason`) | `EnrollmentTriggerTest.testValidationRules` | Equal start/end date blocked; Dropped without reason blocked | Both blocked | **PASS** |
| SF-08 | Bulk CSV Student import (`students_50.csv`) | `sf data import bulk --line-ending LF` (`750dM00001C6tC7QAJ`) | ≥ 50 records loaded, 0 failed | **55 / 55** loaded (`0` failed) | **PASS** |
| SF-09 | Flows Active status | `FlowDefinitionView` SOQL check | All 3 Flows `IsActive = true` | All 3 active | **PASS** |
| SF-10 | Permission Set Group status | `PermissionSetGroup` SOQL check | `SkillBridge_Counselor_Group` = `Updated` | `Updated` | **PASS** |
| SF-11 | Child-to-parent SOQL | `scripts/soql/relationship_queries.soql` | Returns Student, Batch, Course, Trainer fields | 8 rows returned | **PASS** |
| SF-12 | Parent-to-child SOQL | `scripts/soql/parent_to_child_query.soql` | Returns Batches with nested `Enrollments__r` | 4 batches returned | **PASS** |
| SF-13 | Aggregate SOQL | `scripts/soql/aggregate_query.soql` | Revenue & count grouped by Course | 4 course rows returned | **PASS** |
| SF-14 | SOSL multi-object search | `scripts/apex/sosl_search.apex` | Searches Students, Courses, Trainers for `"Cloud"` | Matched `AWS Cloud Architect Essentials` | **PASS** |
| SF-15 | GraphQL UI API query | `POST /services/data/v62.0/graphql` | Returns `Enrollment__c` nodes with parent fields | `totalCount: 8`, `errors: []` | **PASS** |
| SF-16 | Reports & Dynamic Dashboard | `Report` / `Dashboard` SOQL check | Summary, Matrix deployed; Dashboard `Type = LoggedInUser` | Verified in org | **PASS** |
| SF-17 | Joined Report (`MultiBlock`) | Created via Report Builder & verified via SOQL | Saved in `SkillBridge Reports` | `Enrollment_Payment_Joined` (`00OdM00000WbNEXUA3`, `MultiBlock`) live | **PASS** |
| SF-18 | Email Deliverability | Setup → Email → Deliverability | Access level = `All email` | Confirmed **`All email`** | **PASS** |
| SF-19 | `PaymentTrigger` sync | `PaymentTriggerTest.testInsertUpdateDeleteUndeleteSync` | `Amount_Paid__c` synced on insert/update/delete/undelete | `8k → 13k → 5k → 13k` (`100%` trigger / `95%` handler) | **PASS** |
| SF-20 | Role Hierarchy & PSG/PS Assignments | Live `User` & `PermissionSetAssignment` SOQL | Admin, Counselor, Trainer assigned | `SkillBridge_Admin`, `SkillBridge_Counselor`+PSG, `SkillBridge_Trainer`+PS | **PASS** |
| SF-21 | Home Page Screen Flow (end-to-end) | Live form submit (`Sakshi Email Verify`, a test inbox) | Creates `Student__c` + `Enrollment__c` | Created `a04dM000006snzZQAQ` / **`ENR-00008`** (`a02dM00000kzR5dQAE`) | **PASS** |
| SF-22 | Confirmation Email Flow | Live SOQL check on `ENR-00008` after Screen Flow | `Confirmation_Sent__c = true` (no fault hit) | **`Confirmation_Sent__c = true`** (email received in the test inbox) | **PASS** |
| SF-23 | Scheduled 3-Day Payment Reminder Flow | Setup → Monitoring → Time-Based Automations | Queued `-3 Days` before `Due_Date__c` | **`8`** queued `Flow Scheduled Path` jobs (`ENR-00008` → `02/01/2027, 12:00 am`) | **PASS** |
| SF-24 | Data Import Wizard (`Upsert` by `Email__c`) | Setup → Data Import Wizard (`students_50.csv`) | `55` processed, `0` failed, `0` duplicates | Job **`750dM00001C7x2QQAR`**: `55/0` `Completed`; `56` total (`55` + `1` test) | **PASS** |
| SF-25 | Joined Report active-only filter | Report Builder (`Status != Dropped`) | Matches Summary/Matrix/Dashboard (`₹1,92,000 / ₹75,000`) | Block 1: `8` rows, `₹1,92,000 / ₹75,000` (excl. `ENR-00007`) | **PASS** |
| SF-26 | Counselor enrolls and records a payment for records they do not own | `SecurityAccessTest.counselorCanEnrollAndRecordPayment` | Enrollment + Payment saved in user mode; `Amount_Paid__c = 4000` | Matched | **PASS** |
| SF-27 | Trainer sees roster, no fee or payment access | `SecurityAccessTest.trainerSeesRosterWithoutFees` | Student and Enrollment visible; fee fields and `Payment__c` not accessible | Matched | **PASS** |
| SF-28 | Record type layouts for Counselor/Trainer profile | `ProfileLayout` Tooling API query | Online and Classroom layouts assigned | Assigned | **PASS** |
| SF-29 | Counselor has permission to run the screen flow | `PermissionSet` SOQL on `SkillBridge_Counselor_Group` | `PermissionsRunFlow = true` | `true` | **PASS** |
| SF-30 | Screen flow on a full batch rolls back the new student (run as Admin) | Home Page flow, batch capacity temporarily set to its enrolled count | Error screen; no Student record left behind | Error screen shown; 0 records created; capacity restored | **PASS** |
| SF-31 | Same run while logged in as the Counselor | Login As Counselor | Error screen; no Student record left behind | Not run: Login As is disabled in the org. Counselor access is covered by SF-26 and SF-29 | **SKIPPED** |

---

## Part B: Database & Programming (SQLite + Python 3.13)
- **Automated Suite**: `python -m unittest discover -s part_b/tests -v`
- **Result**: **`11 / 11` Passed (`100%`)**, `0` Failed

| ID | Test Scenario | Test / Verification | Expected Result | Actual Result | Status |
| --- | --- | --- | --- | --- | --- |
| DB-01 | ABC interface & polymorphism | `test_abc_and_polymorphism` | `Reportable`/`Person` cannot instantiate; `Student`/`Trainer` override methods | Verified | **PASS** |
| DB-02 | Encapsulation property validation | `test_encapsulation_validation` | Blank name, invalid email, bad education level, negative exp rejected | All raised `ValidationError` | **PASS** |
| DB-03 | Student CRUD + cache + FK restrict | `test_student_crud_and_errors` | Create/Read/Update/Delete ok; duplicate email & enrolled delete blocked | Verified | **PASS** |
| DB-04 | Trainer CRUD + polymorphic directory | `test_trainer_crud_and_polymorphic_directory` | Full CRUD ok; `list_all_people()` contains both roles | Verified | **PASS** |
| DB-05 | SQLite PK/FK/UNIQUE/CHECK constraints | `test_database_constraints` | Bad dates, dup enrollment, Dropped w/o reason, amount=0, bad FK rejected | All raised `IntegrityError` | **PASS** |
| DB-06 | Pending fees JOIN query | `test_required_sql_queries_view_and_index` | Returns active enrollments with `pending_fee > 0` | 5 rows (`22k` down to `8k`) | **PASS** |
| DB-07 | Revenue `GROUP BY` + `HAVING > 20000` | `test_required_sql_queries_view_and_index` | Filters courses exceeding `20,000` collected | 2 rows (`SF-PD1-201`: `65k`, `SF-ADM-101`: `55k`) | **PASS** |
| DB-08 | Above-average enrollment subquery | `test_required_sql_queries_view_and_index` | Courses > avg `2.25` active enrollments | 2 rows (`SF-ADM-101`: `4`, `SF-PD1-201`: `3`) | **PASS** |
| DB-09 | View `v_enrollment_summary` | `test_required_sql_queries_view_and_index` | Live computed `amount_paid` & `balance_due` | 10 rows returned | **PASS** |
| DB-10 | Index `idx_enrollments_batch_student` | `EXPLAIN QUERY PLAN` | Uses composite index on `WHERE batch_id = 1` | `SEARCH enrollments USING INDEX idx_enrollments_batch_student` | **PASS** |
| DB-11 | Atomic commit (enrollment + payment) | `test_atomic_transaction_commit` | Both tables increment by `+1` | Verified (`+1`, `+1`) | **PASS** |
| DB-12 | Rollback on simulated gateway failure | `test_atomic_transaction_rollback_simulated_failure` | Both rolled back; 0 orphaned rows | `enrollments: 10→10`, `payments: 9→9` | **PASS** |
| DB-13 | Rollback on payment CHECK / UNIQUE failure | `test_atomic_transaction_rollback_payment_constraint_failure` | Enrollment rolled back when payment fails | 0 orphaned rows | **PASS** |
| DB-14 | Rollback on full batch | `test_atomic_transaction_rollback_batch_full` | Transaction aborted before insert | 0 orphaned rows | **PASS** |
| DB-15 | Re-enrollment after Drop (partial unique index) | `test_reenroll_after_drop_allowed` | Re-enroll succeeds; 2nd active enrollment blocked | Verified | **PASS** |
