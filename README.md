# SkillBridge Academy — Training Institute Management System

Complete implementation of the **Mini Project: Training Institute Management System** (`Mini_Project_Training_Institute.pdf`) covering:
- **Part A:** Salesforce Lightning App (`skillbridge-org`) — data model, 55-record CSV import, assigned role hierarchy & FLS security (`Admin` / `Counselor` / `Trainer`), validation rules, formulas, Online/Classroom record types & cleaned layouts, 3 Active Flows (Screen Flow embedded on App Home Page), bulkified `EnrollmentTrigger` & `PaymentTrigger` (`95%` org-wide coverage), SOQL/SOSL/GraphQL queries, Summary/Matrix/Joined reports, and Dynamic Dashboard.
- **Part B:** Relational Database & OOP Console App — 3NF ER diagram, SQLite schema with PK/FK/UNIQUE/CHECK constraints, view & index, required SQL queries, atomic enrollment+payment transaction with rollback guarantee, OOP Python 3 CLI (`ABC`, inheritance, encapsulation, overriding, caching, custom exceptions), and automated tests.
- **Part C:** AI-Assisted Development (ADLC) evidence — prompt, output summary, manual review refinements, and ADLC stage mapping.

> All data in this repository is strictly **synthetic** (`@example.com`, fictional names). No real client or employee information is included.

---

## Repository Structure

```text
Training_Institute_Management_System/
├── force-app/main/default/     # Part A: Salesforce DX metadata (deployed & verified)
│   ├── applications/           # SkillBridge_Academy Lightning App
│   ├── classes/                # EnrollmentTriggerHandler, PaymentTriggerHandler, trigger & access tests
│   ├── dashboards/             # SkillBridge_Executive_Dashboard (LoggedInUser)
│   ├── flexipages/             # SkillBridge_Academy_Home (embeds Screen Flow)
│   ├── flows/                  # 3 Active Flows (Email, 3-Day Reminder, Screen Flow)
│   ├── layouts/                # Online/Classroom Batch (cleaned actions) + object layouts
│   ├── objects/                # 6 custom objects, formulas, roll-up, validations, RTs
│   ├── permissionsetgroups/    # SkillBridge_Counselor_Group
│   ├── permissionsets/         # Counselor, Trainer (fees hidden), Enrollment Ops
│   ├── profiles/               # Record type layout assignments (Admin, Standard Platform User)
│   ├── reports/                # Summary & Matrix (active-only); live Joined in org (XML template in docs/)
│   ├── sharingRules/           # Student records shared to Counselors (edit)
│   ├── roles/                  # Admin -> Counselor -> Trainer hierarchy (assigned to org users)
│   ├── tabs/                   # 6 custom object tabs
│   └── triggers/               # Bulkified EnrollmentTrigger & PaymentTrigger
├── data/students_50.csv        # 55 synthetic student records loaded into Salesforce
├── scripts/
│   ├── soql/                   # Child-to-parent, parent-to-child, aggregate, GraphQL
│   └── apex/                   # SOSL search + sample data seeder
├── part_b/                     # Part B: SQLite 3NF Database & Python OOP CLI
│   ├── app/                    # exceptions.py, models.py, repository.py, main.py
│   ├── data/skillbridge.db     # Pre-seeded SQLite database
│   ├── docs/                   # er_diagram.md, sql_verification.md
│   ├── sql/                    # schema.sql, seed.sql, queries.sql
│   └── tests/test_part_b.py    # 11 automated unit & integration tests
└── docs/
    ├── part_a_verification.md  # Org deploy, tests, data load, manual UI steps
    ├── part_c_ai_adlc.md       # Prompt, output summary, refinements & ADLC map
    ├── test_cases_and_results.md # Combined Part A + Part B test matrix
    ├── demo/                   # Demo video (voiceover + burned-in subtitles) and .srt
    ├── demo_script.md          # 3–5 minute live demo walkthrough
    ├── screenshots_checklist.md# Checklist of all 17 visual captures
    ├── screenshots/            # All 17 captures complete (01,03,04,08,15-17 UI; 02,05-07,09 CLI/API; 10-14 Part B)
    └── templates/              # Joined report reference XML
```

---

## Quick Start — Part B (Database & Python CLI)

Requires **Python 3.10+** (standard library only — `sqlite3`, `abc`, `unittest`).

### 1. Run the Interactive Console CLI
```powershell
python -m part_b.app.main
```
Automatically initializes and seeds `part_b/data/skillbridge.db` on first run if empty.

### 2. Run Automated Tests (11/11 Passing)
```powershell
python -m unittest discover -s part_b/tests -v
```

### 3. Rebuild Database & Run SQL Queries Directly
If `sqlite3` CLI is installed (or via Python `sqlite3`):
```powershell
Remove-Item part_b/data/skillbridge.db -ErrorAction SilentlyContinue
sqlite3 part_b/data/skillbridge.db ".read part_b/sql/schema.sql"
sqlite3 part_b/data/skillbridge.db ".read part_b/sql/seed.sql"
sqlite3 -header -column part_b/data/skillbridge.db ".read part_b/sql/queries.sql"
```

---

## Part A — Salesforce Quick Reference (`skillbridge-org`)
- **Apex Test Run (`707dM000029r87L`)**: `10/10` methods (`12` incl. 2 `@TestSetup`) passed (`100%`), `EnrollmentTrigger` `100%`, `EnrollmentTriggerHandler` `95%`, `PaymentTrigger` `100%`, `PaymentTriggerHandler` `95%`, Org-Wide `95%`.
- **Bulk Student Import (`750dM00001C6tC7QAJ`)**: `55/55` records imported from `data/students_50.csv`.
- **Note on Part B CLI CRUD**: Interactive CRUD covers `Student` and `Trainer` (demonstrating the `Person` subclass hierarchy); `Enrollment + Payment` is handled via the atomic transaction option, while `Courses` and `Batches` are read-only reference records in the CLI.
- **Live Query Verification**:
  ```powershell
  sf data query --target-org skillbridge-org --file scripts/soql/relationship_queries.soql
  sf data query --target-org skillbridge-org --file scripts/soql/parent_to_child_query.soql
  sf data query --target-org skillbridge-org --file scripts/soql/aggregate_query.soql
  sf apex run --target-org skillbridge-org --file scripts/apex/sosl_search.apex
  ```

---

## Documentation Links
- **[Consolidated Final Report PDF (all 17 screenshots embedded)](docs/SkillBridge_Final_Report.pdf)**
- [Demo Video (about 5 minutes)](docs/demo/SkillBridge_Demo.mp4) · [Subtitles](docs/demo/SkillBridge_Demo.srt)
- [Part A Verification & Manual UI Steps](docs/part_a_verification.md)
- [Part B ER Diagram & 3NF Normalization](part_b/docs/er_diagram.md)
- [Part B SQL Verification Outputs](part_b/docs/sql_verification.md)
- [Part C AI-Assisted Development (ADLC)](docs/part_c_ai_adlc.md)
- [Combined Test Cases & Results](docs/test_cases_and_results.md)
- [3–5 Minute Demo Script](docs/demo_script.md)
- [Screenshots Checklist (17 Captures)](docs/screenshots_checklist.md)
