# Part A: Salesforce Verification

- **Org**: `skillbridge-org` (Developer Edition, synthetic data only)
- **Last verified**: 2026-12-30

## Deployed components
| Area | Components |
| --- | --- |
| App | `SkillBridge_Academy` with 6 custom tabs and a Home page holding the screen flow |
| Objects | `Student__c`, `Course__c`, `Trainer__c`, `Batch__c`, `Enrollment__c` (junction), `Payment__c` |
| Formulas and roll-up | `Balance_Due__c`, `Course_Name__c`, `Batch_Duration__c`, `Available_Seats__c`, `Total_Enrolled__c` (excludes Dropped) |
| Validation rules | `End_Date_After_Start_Date`, `Drop_Reason_Required_When_Dropped` |
| Record types | `Batch__c`: Online and Classroom, each with its own layout |
| Security | 3 roles, 3 permission sets, `SkillBridge_Counselor_Group`, sharing rule `Students_To_Counselors` |
| Flows | `Enrollment_Confirmation_Email`, `Enrollment_Payment_Reminder`, `Register_And_Enroll_Student` |
| Apex | `EnrollmentTrigger`, `PaymentTrigger`, their handlers and 3 test classes |
| Analytics | Summary, Matrix and Joined reports; `SkillBridge_Executive_Dashboard` |

## Results
| Check | Result | Evidence |
| --- | --- | --- |
| Data Import Wizard upsert | 55 processed, 0 failed; 56 students in org (1 from the screen flow) | [03](screenshots/03_data_load_job.png) |
| Enrollments | 9 total, 8 active; ₹1,92,000 billed, ₹1,17,000 collected, ₹75,000 pending | [15](screenshots/15_report_summary.png) |
| Apex run `707dM000029sRA6` | 10/10 methods (12 with setup), 95% org-wide; triggers 100%, handlers 95% | [20](screenshots/20_apex_tests.png) |
| Trainer access | Read only; no fee fields, no `Payment__c` | [19](screenshots/19_security_roles_fls.png) |
| Flows | 3 active; `ENR-00008` confirmation ticked and email received; 8 reminders queued | [13](screenshots/13_confirmation_sent.png), [14](screenshots/14_scheduled_reminders_queue.png) |
| Queries | SOQL, SOSL and GraphQL run without errors | [21](screenshots/21_soql_relationship.png), [23](screenshots/23_sosl_graphql.png) |

## Open items and limits
- Screen flow was not run while logged in as the Counselor (SF-31, skipped: Login As is disabled). The full-batch rollback passed as Admin (SF-30, [29](screenshots/29_flow_full_batch_rollback.png)).
- Daily single-email limit can be reached; the flows then take their fault path.
- Joined report is built in the org; it cannot be deployed through the Metadata API (XML in `docs/templates/`).

## Commands
```powershell
sf project deploy start --target-org skillbridge-org --source-dir force-app
sf apex run test --target-org skillbridge-org --test-level RunLocalTests --code-coverage --result-format human --wait 10
sf data query --target-org skillbridge-org --file scripts/soql/aggregate_query.soql
```
