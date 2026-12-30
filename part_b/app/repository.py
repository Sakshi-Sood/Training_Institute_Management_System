"""SQLite repository layer with CRUD, in-memory cache, analytics, and atomic transactions."""

from __future__ import annotations

from contextlib import closing
from pathlib import Path
import sqlite3
from typing import Any, Optional

from .exceptions import (
    BatchFullError,
    DuplicateRecordError,
    NotFoundError,
    TransactionRollbackError,
    ValidationError,
)
from .models import Person, Student, Trainer

PART_B_DIR = Path(__file__).resolve().parent.parent
DEFAULT_DB_PATH = PART_B_DIR / "data" / "skillbridge.db"
SCHEMA_PATH = PART_B_DIR / "sql" / "schema.sql"
SEED_PATH = PART_B_DIR / "sql" / "seed.sql"


class SkillBridgeRepository:
    """Data-access layer enforcing PRAGMA foreign_keys, caching, and atomic transactions."""

    def __init__(self, db_path: Path | str = DEFAULT_DB_PATH) -> None:
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        # In-memory cache (dict collection) keyed by entity ID
        self._student_cache: dict[int, Student] = {}
        self._trainer_cache: dict[int, Trainer] = {}

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(str(self.db_path), isolation_level=None)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON;")
        return conn

    def initialize_db(self, seed_if_empty: bool = True) -> None:
        """Create schema (tables, constraints, view, index) and optionally load synthetic seed."""
        schema_sql = SCHEMA_PATH.read_text(encoding="utf-8")
        with closing(self._connect()) as conn:
            conn.executescript(schema_sql)
            conn.execute("PRAGMA foreign_keys = ON;")
            if seed_if_empty:
                count = conn.execute("SELECT COUNT(*) FROM courses").fetchone()[0]
                if count == 0:
                    seed_sql = SEED_PATH.read_text(encoding="utf-8")
                    conn.executescript(seed_sql)
        self.refresh_caches()

    def refresh_caches(self) -> None:
        """Load Student and Trainer entities into in-memory dictionary caches."""
        self._student_cache.clear()
        self._trainer_cache.clear()
        for s in self.list_students():
            if s.entity_id is not None:
                self._student_cache[s.entity_id] = s
        for t in self.list_trainers():
            if t.entity_id is not None:
                self._trainer_cache[t.entity_id] = t

    # =========================================================================
    # STUDENT CRUD
    # =========================================================================
    def create_student(self, student: Student) -> Student:
        try:
            with closing(self._connect()) as conn:
                cur = conn.execute(
                    """
                    INSERT INTO students (full_name, email, phone, city, date_of_birth, education_level, status)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        student.full_name,
                        student.email,
                        student.phone,
                        student.city,
                        student.date_of_birth,
                        student.education_level,
                        student.status,
                    ),
                )
                student.entity_id = int(cur.lastrowid)
                self._student_cache[student.entity_id] = student
                return student
        except sqlite3.IntegrityError as exc:
            msg = str(exc)
            if "UNIQUE" in msg:
                raise DuplicateRecordError(f"A student with email '{student.email}' already exists.") from exc
            raise ValidationError(f"Database constraint violation: {msg}") from exc

    def get_student(self, student_id: int) -> Student:
        if student_id in self._student_cache:
            return self._student_cache[student_id]
        with closing(self._connect()) as conn:
            row = conn.execute("SELECT * FROM students WHERE student_id = ?", (student_id,)).fetchone()
        if not row:
            raise NotFoundError(f"Student ID {student_id} not found.")
        student = self._row_to_student(row)
        self._student_cache[student_id] = student
        return student

    def list_students(self) -> list[Student]:
        with closing(self._connect()) as conn:
            rows = conn.execute("SELECT * FROM students ORDER BY student_id").fetchall()
        students = [self._row_to_student(r) for r in rows]
        self._student_cache = {s.entity_id: s for s in students if s.entity_id is not None}
        return students

    def update_student(self, student: Student) -> Student:
        if student.entity_id is None:
            raise ValidationError("Student ID is required for update.")
        try:
            with closing(self._connect()) as conn:
                cur = conn.execute(
                    """
                    UPDATE students
                    SET full_name = ?, email = ?, phone = ?, city = ?,
                        date_of_birth = ?, education_level = ?, status = ?
                    WHERE student_id = ?
                    """,
                    (
                        student.full_name,
                        student.email,
                        student.phone,
                        student.city,
                        student.date_of_birth,
                        student.education_level,
                        student.status,
                        student.entity_id,
                    ),
                )
                if cur.rowcount == 0:
                    raise NotFoundError(f"Student ID {student.entity_id} not found.")
            self._student_cache[student.entity_id] = student
            return student
        except sqlite3.IntegrityError as exc:
            if "UNIQUE" in str(exc):
                raise DuplicateRecordError(f"Email '{student.email}' is already used.") from exc
            raise ValidationError(f"Constraint violation: {exc}") from exc

    def delete_student(self, student_id: int) -> None:
        try:
            with closing(self._connect()) as conn:
                cur = conn.execute("DELETE FROM students WHERE student_id = ?", (student_id,))
                if cur.rowcount == 0:
                    raise NotFoundError(f"Student ID {student_id} not found.")
            self._student_cache.pop(student_id, None)
        except sqlite3.IntegrityError as exc:
            raise ValidationError(
                f"Cannot delete Student ID {student_id}: dependent enrollments exist."
            ) from exc

    # =========================================================================
    # TRAINER CRUD
    # =========================================================================
    def create_trainer(self, trainer: Trainer) -> Trainer:
        try:
            with closing(self._connect()) as conn:
                cur = conn.execute(
                    """
                    INSERT INTO trainers (full_name, email, phone, specialization, experience_years, is_active)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    (
                        trainer.full_name,
                        trainer.email,
                        trainer.phone,
                        trainer.specialization,
                        trainer.experience_years,
                        1 if trainer.is_active else 0,
                    ),
                )
                trainer.entity_id = int(cur.lastrowid)
                self._trainer_cache[trainer.entity_id] = trainer
                return trainer
        except sqlite3.IntegrityError as exc:
            if "UNIQUE" in str(exc):
                raise DuplicateRecordError(f"A trainer with email '{trainer.email}' already exists.") from exc
            raise ValidationError(f"Database constraint violation: {exc}") from exc

    def get_trainer(self, trainer_id: int) -> Trainer:
        if trainer_id in self._trainer_cache:
            return self._trainer_cache[trainer_id]
        with closing(self._connect()) as conn:
            row = conn.execute("SELECT * FROM trainers WHERE trainer_id = ?", (trainer_id,)).fetchone()
        if not row:
            raise NotFoundError(f"Trainer ID {trainer_id} not found.")
        trainer = self._row_to_trainer(row)
        self._trainer_cache[trainer_id] = trainer
        return trainer

    def list_trainers(self) -> list[Trainer]:
        with closing(self._connect()) as conn:
            rows = conn.execute("SELECT * FROM trainers ORDER BY trainer_id").fetchall()
        trainers = [self._row_to_trainer(r) for r in rows]
        self._trainer_cache = {t.entity_id: t for t in trainers if t.entity_id is not None}
        return trainers

    def update_trainer(self, trainer: Trainer) -> Trainer:
        if trainer.entity_id is None:
            raise ValidationError("Trainer ID is required for update.")
        try:
            with closing(self._connect()) as conn:
                cur = conn.execute(
                    """
                    UPDATE trainers
                    SET full_name = ?, email = ?, phone = ?, specialization = ?,
                        experience_years = ?, is_active = ?
                    WHERE trainer_id = ?
                    """,
                    (
                        trainer.full_name,
                        trainer.email,
                        trainer.phone,
                        trainer.specialization,
                        trainer.experience_years,
                        1 if trainer.is_active else 0,
                        trainer.entity_id,
                    ),
                )
                if cur.rowcount == 0:
                    raise NotFoundError(f"Trainer ID {trainer.entity_id} not found.")
            self._trainer_cache[trainer.entity_id] = trainer
            return trainer
        except sqlite3.IntegrityError as exc:
            if "UNIQUE" in str(exc):
                raise DuplicateRecordError(f"Email '{trainer.email}' is already used.") from exc
            raise ValidationError(f"Constraint violation: {exc}") from exc

    def delete_trainer(self, trainer_id: int) -> None:
        with closing(self._connect()) as conn:
            cur = conn.execute("DELETE FROM trainers WHERE trainer_id = ?", (trainer_id,))
            if cur.rowcount == 0:
                raise NotFoundError(f"Trainer ID {trainer_id} not found.")
        self._trainer_cache.pop(trainer_id, None)

    def list_all_people(self) -> list[Person]:
        """Return polymorphic list combining Students and Trainers."""
        people: list[Person] = []
        people.extend(self.list_students())
        people.extend(self.list_trainers())
        return people

    # =========================================================================
    # ATOMIC TRANSACTION: SAVE ENROLLMENT + PAYMENT TOGETHER
    # =========================================================================
    def enroll_with_payment(
        self,
        student_id: int,
        batch_id: int,
        total_fee: float,
        due_date: str,
        payment_amount: float,
        payment_method: str,
        transaction_ref: str,
        payment_date: Optional[str] = None,
        simulate_payment_failure: bool = False,
    ) -> tuple[int, int]:
        """
        Atomically create an enrollment and its initial payment in ONE SQLite transaction.
        If ANY step fails (invalid FK, duplicate enrollment, batch full, invalid payment,
        or simulated payment failure), BOTH writes are rolled back leaving 0 orphaned rows.
        """
        conn = self._connect()
        try:
            conn.execute("BEGIN IMMEDIATE;")

            # 1. Verify batch exists and has capacity
            batch = conn.execute(
                "SELECT batch_id, batch_name, max_capacity FROM batches WHERE batch_id = ?",
                (batch_id,),
            ).fetchone()
            if not batch:
                raise NotFoundError(f"Batch ID {batch_id} does not exist.")

            enrolled_count = conn.execute(
                "SELECT COUNT(*) FROM enrollments WHERE batch_id = ? AND status <> 'Dropped'",
                (batch_id,),
            ).fetchone()[0]
            if enrolled_count >= batch["max_capacity"]:
                raise BatchFullError(
                    f"Batch '{batch['batch_name']}' is full ({enrolled_count}/{batch['max_capacity']})."
                )

            # 2. Insert enrollment
            enr_cur = conn.execute(
                """
                INSERT INTO enrollments (student_id, batch_id, status, total_fee, due_date)
                VALUES (?, ?, 'Enrolled', ?, ?)
                """,
                (student_id, batch_id, total_fee, due_date),
            )
            enrollment_id = int(enr_cur.lastrowid)

            # 3. Simulate external payment gateway failure if requested
            if simulate_payment_failure:
                raise RuntimeError("Simulated payment gateway timeout after enrollment insert.")

            # 4. Insert initial payment
            if payment_date:
                pay_cur = conn.execute(
                    """
                    INSERT INTO payments (enrollment_id, amount, payment_date, payment_method, status, transaction_ref)
                    VALUES (?, ?, ?, ?, 'Completed', ?)
                    """,
                    (enrollment_id, payment_amount, payment_date, payment_method, transaction_ref),
                )
            else:
                pay_cur = conn.execute(
                    """
                    INSERT INTO payments (enrollment_id, amount, payment_method, status, transaction_ref)
                    VALUES (?, ?, ?, 'Completed', ?)
                    """,
                    (enrollment_id, payment_amount, payment_method, transaction_ref),
                )
            payment_id = int(pay_cur.lastrowid)

            conn.execute("COMMIT;")
            return enrollment_id, payment_id
        except Exception as exc:
            if conn.in_transaction:
                conn.execute("ROLLBACK;")
            raise TransactionRollbackError(
                f"Transaction rolled back (0 orphaned rows saved): {exc}"
            ) from exc
        finally:
            conn.close()

    # =========================================================================
    # QUERIES / ANALYTICS
    # =========================================================================
    def list_batches(self) -> list[dict[str, Any]]:
        with closing(self._connect()) as conn:
            rows = conn.execute(
                """
                SELECT b.batch_id, b.batch_name, c.course_name, b.delivery_mode,
                       b.start_date, b.end_date, b.max_capacity,
                       COUNT(CASE WHEN e.status <> 'Dropped' THEN e.enrollment_id END) AS enrolled_count
                FROM batches b
                JOIN courses c ON c.course_id = b.course_id
                LEFT JOIN enrollments e ON e.batch_id = b.batch_id
                GROUP BY b.batch_id
                ORDER BY b.batch_id
                """
            ).fetchall()
        return [dict(r) for r in rows]

    def get_pending_fee_students(self) -> list[dict[str, Any]]:
        sql = """
        SELECT
            s.student_id,
            s.full_name,
            c.course_name,
            b.batch_name,
            e.total_fee,
            COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0) AS amount_paid,
            ROUND(e.total_fee - COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0), 2) AS pending_fee,
            e.due_date
        FROM students s
        JOIN enrollments e ON e.student_id = s.student_id
        JOIN batches     b ON b.batch_id   = e.batch_id
        JOIN courses     c ON c.course_id  = b.course_id
        LEFT JOIN payments p ON p.enrollment_id = e.enrollment_id
        WHERE e.status <> 'Dropped'
        GROUP BY e.enrollment_id, s.student_id, s.full_name, c.course_name, b.batch_name, e.total_fee, e.due_date
        HAVING pending_fee > 0
        ORDER BY pending_fee DESC, e.due_date ASC;
        """
        with closing(self._connect()) as conn:
            return [dict(r) for r in conn.execute(sql).fetchall()]

    def get_revenue_above(self, threshold: float = 20000.0) -> list[dict[str, Any]]:
        sql = """
        SELECT
            c.course_code,
            c.course_name,
            COUNT(DISTINCT CASE WHEN e.status <> 'Dropped' THEN e.enrollment_id END) AS active_enrollments,
            ROUND(COALESCE(SUM(CASE WHEN p.status = 'Completed' THEN p.amount ELSE 0 END), 0), 2) AS collected_revenue
        FROM courses c
        JOIN batches     b ON b.course_id  = c.course_id
        JOIN enrollments e ON e.batch_id   = b.batch_id
        LEFT JOIN payments p ON p.enrollment_id = e.enrollment_id
        GROUP BY c.course_id, c.course_code, c.course_name
        HAVING collected_revenue > ?
        ORDER BY collected_revenue DESC;
        """
        with closing(self._connect()) as conn:
            return [dict(r) for r in conn.execute(sql, (threshold,)).fetchall()]

    def get_above_average_courses(self) -> list[dict[str, Any]]:
        sql = """
        SELECT
            c.course_code,
            c.course_name,
            COUNT(e.enrollment_id) AS active_enrollments
        FROM courses c
        JOIN batches     b ON b.course_id = c.course_id
        JOIN enrollments e ON e.batch_id  = b.batch_id
        WHERE e.status <> 'Dropped'
        GROUP BY c.course_id, c.course_code, c.course_name
        HAVING COUNT(e.enrollment_id) > (
            SELECT AVG(course_count)
            FROM (
                SELECT COUNT(e2.enrollment_id) AS course_count
                FROM courses c2
                LEFT JOIN batches     b2 ON b2.course_id = c2.course_id
                LEFT JOIN enrollments e2 ON e2.batch_id  = b2.batch_id AND e2.status <> 'Dropped'
                GROUP BY c2.course_id
            )
        )
        ORDER BY active_enrollments DESC;
        """
        with closing(self._connect()) as conn:
            return [dict(r) for r in conn.execute(sql).fetchall()]

    def get_enrollment_summary_view(self) -> list[dict[str, Any]]:
        with closing(self._connect()) as conn:
            return [dict(r) for r in conn.execute("SELECT * FROM v_enrollment_summary ORDER BY enrollment_id").fetchall()]

    def count_rows(self, table: str) -> int:
        allowed = {"students", "courses", "trainers", "batches", "enrollments", "payments"}
        if table not in allowed:
            raise ValidationError(f"Unsupported table: {table}")
        with closing(self._connect()) as conn:
            return int(conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0])

    @staticmethod
    def _row_to_student(row: sqlite3.Row) -> Student:
        return Student(
            entity_id=row["student_id"],
            full_name=row["full_name"],
            email=row["email"],
            phone=row["phone"],
            city=row["city"],
            date_of_birth=row["date_of_birth"],
            education_level=row["education_level"] or "Graduate",
            status=row["status"],
        )

    @staticmethod
    def _row_to_trainer(row: sqlite3.Row) -> Trainer:
        return Trainer(
            entity_id=row["trainer_id"],
            full_name=row["full_name"],
            email=row["email"],
            phone=row["phone"],
            specialization=row["specialization"],
            experience_years=row["experience_years"],
            is_active=bool(row["is_active"]),
        )
