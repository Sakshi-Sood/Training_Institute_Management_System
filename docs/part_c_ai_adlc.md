# Part C: AI-Assisted Development (ADLC Evidence)

## 1. Selected Artifacts
- **Apex Trigger & Test Class**:
  - `force-app/main/default/triggers/EnrollmentTrigger.trigger`
  - `force-app/main/default/classes/EnrollmentTriggerHandler.cls`
  - `force-app/main/default/classes/EnrollmentTriggerTest.cls`
- **Salesforce Queries**:
  - `scripts/soql/relationship_queries.soql` (child-to-parent dot notation)
  - `scripts/soql/parent_to_child_query.soql` (parent-to-child subquery)
  - `scripts/soql/aggregate_query.soql` (`GROUP BY` + `HAVING`)
  - `scripts/apex/sosl_search.apex` (SOSL across `Student__c`, `Course__c`, `Trainer__c`)
  - `scripts/soql/graphql_uiapi_query.graphql` (GraphQL UI API)
- **Part B Database & OOP Python Module** (review refinements also captured):
  - `part_b/sql/schema.sql`, `part_b/sql/queries.sql`, `part_b/app/repository.py`, `part_b/tests/test_part_b.py`

---

## 2. Exact Prompt Used
> Build a bulkified `EnrollmentTrigger` + `EnrollmentTriggerHandler` (before insert / before update) on `Enrollment__c`:
> - Block enrollment when `Batch__c` is full (`Total_Enrolled__c` + incoming batch enrollments > `Max_Capacity__c`).
> - Prevent duplicate enrollments (same `Student__c` + `Batch__c`, both within the trigger batch and against existing records).
> Write `EnrollmentTriggerTest` covering positive, full-batch block, duplicate block, and bulk insert scenarios (target 100% pass rate & high coverage).
>
> Also generate runnable files for:
> - 2 SOQL relationship queries (one child-to-parent dot notation, one parent-to-child subquery)
> - 1 SOQL aggregate query (total revenue/enrollments grouped by course)
> - 1 SOSL search query across Students/Courses/Trainers
> - 1 GraphQL (`uiapi`) query example

---

## 3. Initial AI Output Excerpt (Before Review Refinements)
Below is the representative initial draft generated for `EnrollmentTriggerHandler.cls` before human review refinements were applied:

```apex
// Initial draft excerpt (pre-review)
Set<String> existingPairs = new Set<String>();
for (Enrollment__c existing : [
    SELECT Student__c, Batch__c
    FROM Enrollment__c
    WHERE Student__c IN :studentIds AND Batch__c IN :batchIds
]) {
    existingPairs.add(existing.Student__c + '-' + existing.Batch__c);
}

for (Enrollment__c rec : newList) {
    String key = rec.Student__c + '-' + rec.Batch__c;
    if (existingPairs.contains(key)) {
        rec.addError('Duplicate enrollment.');
        continue;
    }
    if (batch.Total_Enrolled__c + incoming + 1 > batch.Max_Capacity__c) {
        rec.addError('Batch is full.');
        continue;
    }
    incoming++;
}
```

### Summary of Full Final Output
1. **Triggers & Handlers (`with sharing`)**:
   - `EnrollmentTrigger` + `EnrollmentTriggerHandler`: zero SOQL/DML inside loops; bulk-fetches active existing enrollments & `Batch__c` capacities; tracks `seenPairs` and `incomingSeatsByBatch` for partial DML (`Database.insert(list, false)`).
   - `PaymentTrigger` + `PaymentTriggerHandler`: keeps `Enrollment__c.Amount_Paid__c` automatically synced with `SUM(Payment__c.Amount__c WHERE Status__c = 'Completed')` across insert/update/delete/undelete.
2. **Unit Test Suites**:
   - `EnrollmentTriggerTest.cls` (7 methods) + `PaymentTriggerTest.cls` (1 comprehensive lifecycle method) → **`8/8` methods (`10` incl. `@TestSetup`) passed, `95%` org-wide coverage**.
3. **Query Scripts**:
   - Child-to-parent SOQL (`Enrollment__c` → `Student__r`, `Batch__r`, `Batch__r.Course__r`, `Batch__r.Trainer__r`).
   - Parent-to-child SOQL (`Batch__c` → `(SELECT ... FROM Enrollments__r)`).
   - Aggregate SOQL (`GROUP BY Batch__r.Course__r.Name HAVING COUNT(Id) > 0`).
   - Executable Anonymous Apex SOSL across `Student__c`, `Course__c`, and `Trainer__c`.
   - GraphQL `uiapi` query over `Enrollment__c`.

### Before vs. After Refinement Highlights
```diff
- WHERE Student__c IN :studentIds AND Batch__c IN :batchIds
+ WHERE Student__c IN :studentIds
+   AND Batch__c IN :batchIds
+   AND Status__c != :STATUS_DROPPED
+   AND Id NOT IN :currentRecordIds
```
```diff
- where: { Status__c: { ne: { value: "Dropped" } } }
+ where: { Status__c: { ne: "Dropped" } }
```
```diff
- UNIQUE (student_id, batch_id)
+ CREATE UNIQUE INDEX IF NOT EXISTS idx_enrollments_active_unique
+   ON enrollments (student_id, batch_id) WHERE status <> 'Dropped';
```

---

## 4. Manual / Review Refinements Made and Why
| # | Artifact | Change Made | Why |
| --- | --- | --- | --- |
| 1 | `EnrollmentTriggerHandler.cls` | Excluded `Status__c == 'Dropped'` from both duplicate detection and seat counting. | Aligns Apex logic with the `Batch__c.Total_Enrolled__c` roll-up filter (`Status__c != 'Dropped'`), releasing seats when students drop. |
| 2 | `EnrollmentTriggerHandler.cls` | Pre-seeded `seenPairs` on `before update` with unchanged active records in the same trigger batch, and excluded `Id NOT IN :currentRecordIds`. | Prevents self-collision on updates while still catching updates colliding with unchanged siblings in the same DML batch. |
| 3 | `Enrollment_Confirmation_Email.flow` & `Enrollment_Payment_Reminder.flow` | Added `<faultConnector>` on `emailSimple` actions; kept `Balance_Due__c` formula check in the Scheduled Path Decision instead of `<start>` filters. | Fresh Developer Edition org email deliverability limits triggered `CANNOT_EXECUTE_FLOW_TRIGGER`, rolling back Enrollment inserts; fault paths keep DML resilient while leaving `Confirmation_Sent__c = false` on email error. |
| 4 | `EnrollmentTriggerTest.cls` | Replaced `Batch__c` reparenting update test with drop → refill → blocked reactivation (full batch + active duplicate). | `Enrollment__c.Batch__c` is a non-reparentable Master-Detail (`reparentableMasterDetail = false`), so Salesforce forbids reassigning it on update. |
| 5 | `Enrollment_Payment_Joined.report-meta.xml` | Moved `MultiBlock` joined report XML to `docs/templates/` and documented Report Builder click steps in `docs/part_a_verification.md`. | Salesforce Metadata API returned `Report is Obsolete` for `MultiBlock` across custom junction objects; moving the template keeps `force-app/` 100% deployable via CLI. |
| 6 | `scripts/soql/*.soql` | Split `parent_to_child_query.soql` into its own file and stripped `//` comments. | `sf data query --file` rejects `//` comments; pure SOQL executes directly from CLI. |
| 7 | `scripts/soql/graphql_uiapi_query.graphql` | Changed `where.Status__c.ne` from `{ value: "Dropped" }` to `"Dropped"`. | Live `/services/data/v62.0/graphql` validation rejected `ObjectValue` on picklist `ne`; plain string returned `totalCount: 7, errors: []`. |
| 8 | `part_b/app/repository.py` | Replaced `with self._connect()` with `contextlib.closing(self._connect())`. | Python's `sqlite3.Connection.__exit__` commits/rolls back without closing file handles, causing Windows `[WinError 32]` locks during test cleanup. |
| 9 | `part_b/sql/queries.sql` & `test_part_b.py` | Updated `EXPLAIN QUERY PLAN` query to filter on leading column `WHERE batch_id = 1`. | When both `(student_id, batch_id)` were supplied, SQLite selected the auto-index for `UNIQUE`; querying by `batch_id` verified `SEARCH enrollments USING INDEX idx_enrollments_batch_student (batch_id=?)`. |

---

## 5. ADLC Process Alignment
| ADLC Stage | How It Was Followed in This Project |
| --- | --- |
| **1. Plan** | Read `Mini_Project_Training_Institute.pdf`, scoped Part A (Salesforce) before Part B (Database & Python), and verified org alias (`skillbridge-org`) and Python/SQLite tooling before generating code. |
| **2. Generate** | Produced clean SFDX metadata, Apex trigger/handler/tests, SQLite 3NF schema/seed/queries, and OOP Python modules using **synthetic data only** (`@example.com`, fictional names). |
| **3. Review & Refine** | Reviewed every generated artifact for bulkification, `with sharing`, FLS isolation (fee fields hidden from Trainers), Flow fault handling, 3NF purity, ABC interface & encapsulation, and explicit SQLite connection closing. |
| **4. Test** | Ran `EnrollmentTriggerTest` in `skillbridge-org` (**7/7 passed, 95% org-wide coverage**) and `part_b/tests/test_part_b.py` (**10/10 passed in 0.619s**). |
| **5. Verify** | Executed all SOQL, SOSL, and GraphQL queries live against `skillbridge-org` (55 students imported via Bulk API); executed all 5 SQL queries + simulated rollback check (**0 orphaned rows**) against `part_b/data/skillbridge.db`. |
| **6. Document** | Captured exact prompt, outputs, refinements, test results (`docs/test_cases_and_results.md`), demo script (`docs/demo_script.md`), and screenshot checklist (`docs/screenshots_checklist.md`). |
