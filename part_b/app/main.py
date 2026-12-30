"""Interactive console CLI for SkillBridge Academy (Part B: OOP + SQLite CRUD & Transactions)."""

from __future__ import annotations

import sys

from .exceptions import SkillBridgeError
from .models import (
    VALID_EDUCATION_LEVELS,
    VALID_SPECIALIZATIONS,
    VALID_STUDENT_STATUSES,
    Student,
    Trainer,
)
from .repository import SkillBridgeRepository


def print_header() -> None:
    print("\n" + "=" * 68)
    print("  SkillBridge Academy - Training Institute Management CLI (Part B)")
    print("=" * 68)
    print("  1. List Directory (Polymorphic Students & Trainers)")
    print("  2. Add Student")
    print("  3. Update Student Status / City")
    print("  4. Delete Student")
    print("  5. Add Trainer")
    print("  6. Update Trainer Experience / Specialization")
    print("  7. Delete Trainer")
    print("  8. List Batches & Capacity")
    print("  9. Enroll Student + Payment (Atomic Transaction)")
    print(" 10. Simulate Failed Payment (Verify Rollback)")
    print(" 11. Run Analytics Queries (Pending Fees / Revenue / Above Avg)")
    print("  0. Exit")
    print("-" * 68)


def _prompt_int(label: str) -> int:
    raw = input(label).strip()
    if not raw.isdigit():
        raise ValueError(f"Expected a positive integer, got {raw!r}.")
    return int(raw)


def _prompt_float(label: str) -> float:
    return float(input(label).strip())


def run_cli(repo: SkillBridgeRepository) -> None:
    while True:
        print_header()
        choice = input("Select option: ").strip()
        try:
            if choice == "1":
                people = repo.list_all_people()
                print(f"\nDirectory ({len(people)} records):")
                for person in people:
                    print("  " + person.get_summary())
            elif choice == "2":
                name = input("Full Name: ")
                email = input("Email: ")
                phone = input("Phone (optional): ")
                city = input("City: ")
                print(f"Education options: {', '.join(VALID_EDUCATION_LEVELS)}")
                edu = input("Education Level [Graduate]: ").strip() or "Graduate"
                student = repo.create_student(
                    Student(full_name=name, email=email, phone=phone, city=city, education_level=edu)
                )
                print("Created ->", student.get_summary())
            elif choice == "3":
                sid = _prompt_int("Student ID to update: ")
                student = repo.get_student(sid)
                print("Current ->", student.get_summary())
                new_city = input(f"New City [{student.city or ''}]: ").strip()
                print(f"Status options: {', '.join(VALID_STUDENT_STATUSES)}")
                new_status = input(f"New Status [{student.status}]: ").strip()
                if new_city:
                    student.city = new_city
                if new_status:
                    student.status = new_status
                repo.update_student(student)
                print("Updated ->", student.get_summary())
            elif choice == "4":
                sid = _prompt_int("Student ID to delete: ")
                repo.delete_student(sid)
                print(f"Deleted Student #{sid}.")
            elif choice == "5":
                name = input("Trainer Name: ")
                email = input("Email: ")
                phone = input("Phone (optional): ")
                print(f"Specialization options: {', '.join(VALID_SPECIALIZATIONS)}")
                spec = input("Specialization [Salesforce]: ").strip() or "Salesforce"
                exp = _prompt_int("Years of Experience: ")
                trainer = repo.create_trainer(
                    Trainer(full_name=name, email=email, phone=phone, specialization=spec, experience_years=exp)
                )
                print("Created ->", trainer.get_summary())
            elif choice == "6":
                tid = _prompt_int("Trainer ID to update: ")
                trainer = repo.get_trainer(tid)
                print("Current ->", trainer.get_summary())
                new_spec = input(f"New Specialization [{trainer.specialization}]: ").strip()
                new_exp = input(f"New Experience Years [{trainer.experience_years}]: ").strip()
                if new_spec:
                    trainer.specialization = new_spec
                if new_exp:
                    trainer.experience_years = int(new_exp)
                repo.update_trainer(trainer)
                print("Updated ->", trainer.get_summary())
            elif choice == "7":
                tid = _prompt_int("Trainer ID to delete: ")
                repo.delete_trainer(tid)
                print(f"Deleted Trainer #{tid}.")
            elif choice == "8":
                print("\nBatches:")
                for b in repo.list_batches():
                    print(
                        f"  #{b['batch_id']} {b['batch_name']} ({b['delivery_mode']}) | "
                        f"{b['course_name']} | {b['enrolled_count']}/{b['max_capacity']} enrolled | "
                        f"{b['start_date']} -> {b['end_date']}"
                    )
            elif choice == "9":
                sid = _prompt_int("Student ID: ")
                bid = _prompt_int("Batch ID: ")
                total_fee = _prompt_float("Total Fee: ")
                due_date = input("Due Date (YYYY-MM-DD): ").strip()
                pay_amt = _prompt_float("Initial Payment Amount: ")
                method = input("Method (UPI/Credit Card/Debit Card/Bank Transfer/Cash/Cheque): ").strip()
                ref = input("Transaction Ref: ").strip()
                eid, pid = repo.enroll_with_payment(
                    student_id=sid,
                    batch_id=bid,
                    total_fee=total_fee,
                    due_date=due_date,
                    payment_amount=pay_amt,
                    payment_method=method,
                    transaction_ref=ref,
                )
                print(f"COMMITTED atomically: Enrollment #{eid} + Payment #{pid}")
            elif choice == "10":
                before_e = repo.count_rows("enrollments")
                before_p = repo.count_rows("payments")
                sid = _prompt_int("Student ID (un-enrolled in target batch): ")
                bid = _prompt_int("Batch ID: ")
                try:
                    repo.enroll_with_payment(
                        student_id=sid,
                        batch_id=bid,
                        total_fee=25000.0,
                        due_date="2027-02-01",
                        payment_amount=10000.0,
                        payment_method="UPI",
                        transaction_ref="TXN-ROLLBACK-DEMO",
                        simulate_payment_failure=True,
                    )
                except SkillBridgeError as err:
                    print(f"Expected Rollback: {err}")
                after_e = repo.count_rows("enrollments")
                after_p = repo.count_rows("payments")
                print(f"Enrollments: {before_e} -> {after_e} | Payments: {before_p} -> {after_p} (0 orphans)")
            elif choice == "11":
                print("\n[A] Students with Pending Fees:")
                for r in repo.get_pending_fee_students():
                    print(
                        f"  {r['full_name']} | {r['batch_name']} | Paid: {r['amount_paid']:.2f} "
                        f"| Pending: {r['pending_fee']:.2f} | Due: {r['due_date']}"
                    )
                print("\n[B] Courses with Collected Revenue > 20,000:")
                for r in repo.get_revenue_above(20000):
                    print(
                        f"  {r['course_code']} {r['course_name']} | Active: {r['active_enrollments']} "
                        f"| Revenue: {r['collected_revenue']:.2f}"
                    )
                print("\n[C] Courses with Above-Average Active Enrollment:")
                for r in repo.get_above_average_courses():
                    print(f"  {r['course_code']} {r['course_name']} | Active: {r['active_enrollments']}")
            elif choice == "0":
                print("Goodbye!")
                break
            else:
                print("Invalid option. Enter 0-11.")
        except (SkillBridgeError, ValueError) as exc:
            print(f"[ERROR] {exc}")


def main() -> int:
    repo = SkillBridgeRepository()
    repo.initialize_db(seed_if_empty=True)
    try:
        run_cli(repo)
    except (EOFError, KeyboardInterrupt):
        print("\nGoodbye!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
