"""Automated tests for Part B: OOP models, SQLite constraints, SQL queries, CRUD, and atomic transactions."""

from __future__ import annotations

from pathlib import Path
import sqlite3
import tempfile
import unittest

from part_b.app.exceptions import (
    DuplicateRecordError,
    NotFoundError,
    TransactionRollbackError,
    ValidationError,
)
from part_b.app.models import Person, Reportable, Student, Trainer
from part_b.app.repository import SkillBridgeRepository


class TestPartB(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.db_path = Path(self._tmp.name) / "test_skillbridge.db"
        self.repo = SkillBridgeRepository(self.db_path)
        self.repo.initialize_db(seed_if_empty=True)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    # --- 1. OOP Design ---
    def test_abc_and_polymorphism(self) -> None:
        with self.assertRaises(TypeError):
            Reportable()  # type: ignore[abstract]
        with self.assertRaises(TypeError):
            Person("Alex", "alex@example.com")  # type: ignore[abstract]

        s = Student("Test Student", "test.s@example.com", city="Pune", entity_id=99)
        t = Trainer("Test Trainer", "test.t@example.com", specialization="Cloud", experience_years=8, entity_id=50)

        self.assertIsInstance(s, Person)
        self.assertIsInstance(t, Person)
        self.assertIsInstance(s, Reportable)
        self.assertEqual(s.role_info(), "Student")
        self.assertEqual(t.role_info(), "Trainer")
        self.assertIn("Pune", s.get_summary())
        self.assertIn("Cloud", t.get_summary())
        self.assertEqual(s.to_report_dict()["role"], "Student")
        self.assertEqual(t.to_report_dict()["experience_years"], 8)

    def test_encapsulation_validation(self) -> None:
        with self.assertRaises(ValidationError):
            Student("", "valid@example.com")
        with self.assertRaises(ValidationError):
            Student("Bad Email", "not-an-email")
        with self.assertRaises(ValidationError):
            Student("Bad Edu", "edu@example.com", education_level="Doctorate")
        with self.assertRaises(ValidationError):
            Trainer("Bad Exp", "exp@example.com", experience_years=-3)

    # --- 2. CRUD & Collections ---
    def test_student_crud_and_errors(self) -> None:
        created = self.repo.create_student(
            Student("Neha Kapoor", "neha.crud@example.com", city="Noida", education_level="Undergraduate")
        )
        self.assertIsNotNone(created.entity_id)

        fetched = self.repo.get_student(created.entity_id)  # type: ignore[arg-type]
        self.assertEqual(fetched.email, "neha.crud@example.com")

        fetched.city = "Gurugram"
        fetched.status = "Graduated"
        self.repo.update_student(fetched)
        self.assertEqual(self.repo.get_student(created.entity_id).city, "Gurugram")  # type: ignore[arg-type]

        with self.assertRaises(DuplicateRecordError):
            self.repo.create_student(Student("Dup", "neha.crud@example.com"))

        self.repo.delete_student(created.entity_id)  # type: ignore[arg-type]
        with self.assertRaises(NotFoundError):
            self.repo.get_student(created.entity_id)  # type: ignore[arg-type]

        # Enrolled student #1 cannot be deleted (ON DELETE RESTRICT)
        with self.assertRaises(ValidationError):
            self.repo.delete_student(1)

    def test_trainer_crud_and_polymorphic_directory(self) -> None:
        created = self.repo.create_trainer(
            Trainer("Kiran Rao", "kiran.rao@example.com", specialization="DevOps", experience_years=5)
        )
        self.assertIsNotNone(created.entity_id)
        created.experience_years = 6
        self.repo.update_trainer(created)
        self.assertEqual(self.repo.get_trainer(created.entity_id).experience_years, 6)  # type: ignore[arg-type]

        people = self.repo.list_all_people()
        roles = {p.role_info() for p in people}
        self.assertEqual(roles, {"Student", "Trainer"})

        self.repo.delete_trainer(created.entity_id)  # type: ignore[arg-type]
        with self.assertRaises(NotFoundError):
            self.repo.get_trainer(created.entity_id)  # type: ignore[arg-type]

    # --- 3. Schema Constraints ---
    def test_database_constraints(self) -> None:
        conn = sqlite3.connect(str(self.db_path))
        conn.execute("PRAGMA foreign_keys = ON;")
        try:
            # end_date <= start_date
            with self.assertRaises(sqlite3.IntegrityError):
                conn.execute(
                    "INSERT INTO batches (batch_name, course_id, delivery_mode, start_date, end_date, max_capacity) "
                    "VALUES ('BAD-DATES', 1, 'Online', '2027-02-01', '2027-02-01', 10)"
                )
            # Duplicate (student_id, batch_id)
            with self.assertRaises(sqlite3.IntegrityError):
                conn.execute(
                    "INSERT INTO enrollments (student_id, batch_id, status, total_fee, due_date) "
                    "VALUES (1, 1, 'Enrolled', 18000, '2027-02-01')"
                )
            # Dropped without drop_reason
            with self.assertRaises(sqlite3.IntegrityError):
                conn.execute(
                    "INSERT INTO enrollments (student_id, batch_id, status, drop_reason, total_fee, due_date) "
                    "VALUES (2, 3, 'Dropped', '   ', 28000, '2027-02-01')"
                )
            # Payment amount <= 0
            with self.assertRaises(sqlite3.IntegrityError):
                conn.execute(
                    "INSERT INTO payments (enrollment_id, amount, payment_method, status, transaction_ref) "
                    "VALUES (1, 0, 'UPI', 'Completed', 'TXN-ZERO')"
                )
            # Invalid foreign key
            with self.assertRaises(sqlite3.IntegrityError):
                conn.execute(
                    "INSERT INTO payments (enrollment_id, amount, payment_method, status, transaction_ref) "
                    "VALUES (9999, 500, 'UPI', 'Completed', 'TXN-BAD-FK')"
                )
        finally:
            conn.close()

    # --- 4. Required SQL Queries, View & Index ---
    def test_required_sql_queries_view_and_index(self) -> None:
        pending = self.repo.get_pending_fee_students()
        self.assertEqual(len(pending), 5)
        self.assertTrue(all(r["pending_fee"] > 0 for r in pending))

        revenue = self.repo.get_revenue_above(20000)
        self.assertEqual(len(revenue), 2)  # SF-PD1-201 (65k) & SF-ADM-101 (55k)
        self.assertEqual(revenue[0]["course_code"], "SF-PD1-201")

        above_avg = self.repo.get_above_average_courses()
        codes = {r["course_code"] for r in above_avg}
        self.assertEqual(codes, {"SF-ADM-101", "SF-PD1-201"})

        summary_rows = self.repo.get_enrollment_summary_view()
        self.assertEqual(len(summary_rows), 10)

        conn = sqlite3.connect(str(self.db_path))
        try:
            idx = conn.execute(
                "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_enrollments_batch_student'"
            ).fetchone()
            self.assertIsNotNone(idx)
            plan = conn.execute(
                "EXPLAIN QUERY PLAN SELECT enrollment_id, student_id FROM enrollments WHERE batch_id = 1"
            ).fetchall()
            self.assertTrue(any("idx_enrollments_batch_student" in str(row) for row in plan))
        finally:
            conn.close()

    # --- 5. Atomic Transaction & Rollback ---
    def test_reenroll_after_drop_allowed(self) -> None:
        # Student #10 is Dropped from Batch #4 in seed.sql; partial unique index allows re-enrollment
        eid, pid = self.repo.enroll_with_payment(
            student_id=10,
            batch_id=4,
            total_fee=32000.0,
            due_date="2027-02-20",
            payment_amount=16000.0,
            payment_method="UPI",
            transaction_ref="TXN-REENROLL-10",
        )
        self.assertGreater(eid, 0)
        self.assertGreater(pid, 0)
        # Second active enrollment for same student+batch must still be blocked
        with self.assertRaises(TransactionRollbackError):
            self.repo.enroll_with_payment(
                student_id=10,
                batch_id=4,
                total_fee=32000.0,
                due_date="2027-02-20",
                payment_amount=5000.0,
                payment_method="UPI",
                transaction_ref="TXN-REENROLL-DUP",
            )

    def test_atomic_transaction_commit(self) -> None:
        before_e = self.repo.count_rows("enrollments")
        before_p = self.repo.count_rows("payments")

        eid, pid = self.repo.enroll_with_payment(
            student_id=1,
            batch_id=3,
            total_fee=28000.0,
            due_date="2027-02-15",
            payment_amount=14000.0,
            payment_method="UPI",
            transaction_ref="TXN-ATOMIC-OK",
        )
        self.assertGreater(eid, 0)
        self.assertGreater(pid, 0)
        self.assertEqual(self.repo.count_rows("enrollments"), before_e + 1)
        self.assertEqual(self.repo.count_rows("payments"), before_p + 1)

    def test_atomic_transaction_rollback_simulated_failure(self) -> None:
        before_e = self.repo.count_rows("enrollments")
        before_p = self.repo.count_rows("payments")

        with self.assertRaises(TransactionRollbackError):
            self.repo.enroll_with_payment(
                student_id=2,
                batch_id=3,
                total_fee=28000.0,
                due_date="2027-02-15",
                payment_amount=10000.0,
                payment_method="UPI",
                transaction_ref="TXN-ATOMIC-FAIL",
                simulate_payment_failure=True,
            )

        self.assertEqual(self.repo.count_rows("enrollments"), before_e)
        self.assertEqual(self.repo.count_rows("payments"), before_p)

    def test_atomic_transaction_rollback_payment_constraint_failure(self) -> None:
        before_e = self.repo.count_rows("enrollments")
        before_p = self.repo.count_rows("payments")

        # Invalid negative payment amount must roll back the enrollment insert too
        with self.assertRaises(TransactionRollbackError):
            self.repo.enroll_with_payment(
                student_id=3,
                batch_id=3,
                total_fee=28000.0,
                due_date="2027-02-15",
                payment_amount=-500.0,
                payment_method="UPI",
                transaction_ref="TXN-BAD-AMOUNT",
            )

        # Duplicate transaction ref must roll back the enrollment insert too
        with self.assertRaises(TransactionRollbackError):
            self.repo.enroll_with_payment(
                student_id=3,
                batch_id=3,
                total_fee=28000.0,
                due_date="2027-02-15",
                payment_amount=5000.0,
                payment_method="UPI",
                transaction_ref="TXN-SQL-1001",  # already exists in seed.sql
            )

        self.assertEqual(self.repo.count_rows("enrollments"), before_e)
        self.assertEqual(self.repo.count_rows("payments"), before_p)

    def test_atomic_transaction_rollback_batch_full(self) -> None:
        conn = sqlite3.connect(str(self.db_path))
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.execute("UPDATE batches SET max_capacity = 1 WHERE batch_id = 3")
        conn.commit()
        conn.close()

        before_e = self.repo.count_rows("enrollments")
        before_p = self.repo.count_rows("payments")

        with self.assertRaises(TransactionRollbackError):
            self.repo.enroll_with_payment(
                student_id=4,
                batch_id=3,
                total_fee=28000.0,
                due_date="2027-02-15",
                payment_amount=10000.0,
                payment_method="UPI",
                transaction_ref="TXN-FULL-BATCH",
            )

        self.assertEqual(self.repo.count_rows("enrollments"), before_e)
        self.assertEqual(self.repo.count_rows("payments"), before_p)


if __name__ == "__main__":
    unittest.main()
