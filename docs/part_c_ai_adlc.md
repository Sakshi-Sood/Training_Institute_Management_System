# Part C: AI-Assisted Development (ADLC Evidence)

## 1. Tool Used
- **Claude Code** (approved Claude extension in VS Code).
- Sample data only; no real client or employee information.
- This section covers the Claude Code work. The initial build used a different tool; see the [Appendix](#appendix-initial-build-google-antigravity).

---

## 2. Apex Class: Batch Row Lock (Overbooking Fix)

**Artifact**: `force-app/main/default/classes/EnrollmentTriggerHandler.cls`

### Prompt (as typed)
> What all things are left to match the final submission deliverables and fix it and report and also, keep the whole folder structure clean

### Output
The review found that the handler read `Batch__c.Total_Enrolled__c` without locking the batch. Claude Code applied:

```apex
Map<Id, Batch__c> batchMap = new Map<Id, Batch__c>([
    SELECT Id, Name, Max_Capacity__c, Total_Enrolled__c
    FROM Batch__c
    WHERE Id IN :batchIds
    FOR UPDATE
]);
```

### Change and Why
| Change | Why |
| --- | --- |
| Added `FOR UPDATE` to the batch query | Two simultaneous transactions could both take the last seat |
| Moved the query above the duplicate check | Also serialises two users creating the same Student + Batch pair |

### Verification
- Run `707dM000029qi3U`: all tests passed, `95%` org-wide coverage.
- Limit: Apex tests cannot run parallel transactions, so the lock itself is not covered by a test.

---

## 3. Apex Test Class: Role Access

**Artifact**: `force-app/main/default/classes/SecurityAccessTest.cls`

### Prompt (as typed)
> First of all fix all the things that according to you are not aligned with the given pdf except the video

### Output
`SecurityAccessTest` with two `System.runAs` tests, written before the fix. Both failed:
- Counselor: `INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY` when enrolling.
- Trainer: expected 1 visible enrollment, got 0.

### Changes and Why
| Change | Why |
| --- | --- |
| `writeRequiresMasterRead = true` on `Enrollment__c.Student__c` and `Batch__c` | Counselors could not enroll into records they do not own |
| View All on `Student__c` for the Trainer permission set | Trainers could not see rosters; fee fields stay hidden |
| Sharing rule `Students_To_Counselors` (edit) | Counselors could not edit students |
| Online / Classroom layouts assigned to Standard Platform User | Both roles got the generic layout |

### Verification
- Run `707dM000029r87L`: `10/10` test methods passed, `95%` org-wide coverage.

---

## 4. ADLC Process Alignment
| Stage | How it was followed |
| --- | --- |
| **1. Plan** | Reviewed the project against `Mini_Project_Training_Institute.pdf` and listed the gaps |
| **2. Generate** | Claude Code wrote the Apex and metadata changes |
| **3. Review** | Changes checked as diffs against the requirements |
| **4. Test** | Failing tests first for role access, then the full Apex run |
| **5. Verify** | Confirmed record access and layout assignments in `skillbridge-org` |
| **6. Document** | Prompts, outputs, changes and reasons recorded here |

---

## Appendix: Initial Build (Google Antigravity)
Kept as a record of how the first version was generated (model: Gemini Helium High).

### Selected Artifacts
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

### Exact Prompt Used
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

### Actual Pre-Refinement AI Outputs & Before/After Diffs
Every diff below is an **exact before/after change** captured from the real files generated and then refined during live deployment and testing in this session (not synthetic or representative placeholders):

#### A. `EnrollmentTriggerTest.cls` — Non-Reparentable Master-Detail Update Test (Actual Initial Output)
```apex
        // Moving e3 into full smallBatch must be blocked.
        e3.Batch__c = smallBatch.Id;
        Database.SaveResult blockedMove = Database.update(e3, false);
        Assert.isFalse(blockedMove.isSuccess(), 'Moving enrollment into a full batch must be blocked.');
```
**Why changed**: Live Apex test run `707dM000029nMVa` failed with `System.SObjectException: Field is not writeable: Enrollment__c.Batch__c` because `Batch__c` has `reparentableMasterDetail = false`. Replaced with drop → refill → blocked reactivation (full batch + active duplicate).

#### B. `Enrollment_Confirmation_Email.flow-meta.xml` — Missing Fault Path (Actual Initial Output)
```xml
        <nameSegment>emailSimple</nameSegment>
    </actionCalls>
```
**Why changed**: Live Apex test run `707dM000029nhIs` failed on 4 tests with `CANNOT_EXECUTE_FLOW_TRIGGER: Probably Limit Exceeded or 0 recipients` (bulk email limits rolled back Enrollment DML). Added `<faultConnector>` routing to `Capture_Email_Fault` so enrollment saves stay resilient while `Confirmation_Sent__c` accurately remains `false` only if email fails. Later live verification with a test inbox (`ENR-00008`) proved **`Confirmation_Sent__c = true`** when Email Deliverability is `All email`.

#### C. `scripts/soql/graphql_uiapi_query.graphql` — Picklist Filter Syntax (Actual Initial Output)
```diff
- where: { Status__c: { ne: { value: "Dropped" } } }
+ where: { Status__c: { ne: "Dropped" } }
```
**Why changed**: Live `POST /services/data/v62.0/graphql` rejected `ObjectValue` for a Picklist `ne` filter; plain string returned `totalCount: 7, errors: []`.

#### D. `part_b/sql/schema.sql` — Active-Only Uniqueness Parity
```diff
- UNIQUE (student_id, batch_id),
+ CREATE UNIQUE INDEX IF NOT EXISTS idx_enrollments_active_unique
+   ON enrollments (student_id, batch_id) WHERE status <> 'Dropped';
```
**Why changed**: Aligns SQLite uniqueness rules with Salesforce `EnrollmentTrigger` so dropped students can re-enroll in the same batch while active duplicates stay blocked.

#### Summary of Final Output
1. **Triggers & Handlers (`with sharing`)**:
   - `EnrollmentTrigger` + `EnrollmentTriggerHandler`: zero SOQL/DML inside loops; bulk-fetches active existing enrollments & `Batch__c` capacities; tracks `seenPairs` and `incomingSeatsByBatch` for partial DML (`Database.insert(list, false)`).
   - `PaymentTrigger` + `PaymentTriggerHandler`: keeps `Enrollment__c.Amount_Paid__c` automatically synced with `SUM(Payment__c.Amount__c WHERE Status__c = 'Completed')` across insert/update/delete/undelete.
2. **Unit Test Suites**:
   - `EnrollmentTriggerTest.cls` (7 methods) + `PaymentTriggerTest.cls` (1 comprehensive lifecycle method) → **`8/8` methods (`10` incl. 2 `@TestSetup`) passed, `95%` org-wide coverage**.
3. **Query Scripts**:
   - Child-to-parent SOQL (`Enrollment__c` → `Student__r`, `Batch__r`, `Batch__r.Course__r`, `Batch__r.Trainer__r`).
   - Parent-to-child SOQL (`Batch__c` → `(SELECT ... FROM Enrollments__r)`).
   - Aggregate SOQL (`GROUP BY Batch__r.Course__r.Name HAVING COUNT(Id) > 0`).
   - Executable Anonymous Apex SOSL across `Student__c`, `Course__c`, and `Trainer__c`.
   - GraphQL `uiapi` query + runnable `scripts/soql/graphql_payload.json`.

---

### Manual / Review Refinements Made and Why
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

### ADLC Process Alignment
| ADLC Stage | How It Was Followed in This Project |
| --- | --- |
| **1. Plan** | Read `Mini_Project_Training_Institute.pdf`, scoped Part A (Salesforce) before Part B (Database & Python), and verified org alias (`skillbridge-org`) and Python/SQLite tooling before generating code. |
| **2. Generate** | Produced clean SFDX metadata, Apex trigger/handler/tests, SQLite 3NF schema/seed/queries, and OOP Python modules using **synthetic data only** (`@example.com`, fictional names). |
| **3. Review & Refine** | Reviewed every generated artifact for bulkification, `with sharing`, FLS isolation (fee fields hidden from Trainers), Flow fault handling, 3NF purity, ABC interface & encapsulation, and explicit SQLite connection closing. |
| **4. Test** | Ran `EnrollmentTriggerTest` + `PaymentTriggerTest` in `skillbridge-org` (**`10/10` methods / `12` incl. 2 `@TestSetup`, `95%` org-wide coverage**) and `part_b/tests/test_part_b.py` (**`11/11` passed**). |
| **5. Verify** | Verified all 5 SOQL/SOSL/GraphQL queries live, live `ENR-00008` Screen Flow + `Confirmation_Sent__c = true`, live queued 3-day `Enrollment_Payment_Reminder` in Time-Based Automations, Data Import Wizard (`students_50.csv`), all 3 active-only reports + Dynamic Dashboard (`₹192K / ₹117K / ₹75K`), and Part B SQL + rollback (`0` orphaned rows). |
| **6. Document** | Captured exact prompt, real pre-refinement snippets/diffs, test results (`docs/test_cases_and_results.md`), demo script (`docs/demo_script.md`), and screenshot checklist (`docs/screenshots_checklist.md`). *(Confirm stage labels match your team's internal ADLC template if required.)* |
