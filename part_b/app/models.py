"""OOP domain models demonstrating ABC interface, inheritance, encapsulation, and overriding."""

from __future__ import annotations

from abc import ABC, abstractmethod
import re
from typing import Any, Optional

from .exceptions import ValidationError

EMAIL_PATTERN = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
VALID_EDUCATION_LEVELS = ("High School", "Undergraduate", "Graduate", "Working Professional")
VALID_STUDENT_STATUSES = ("Active", "Inactive", "Graduated")
VALID_SPECIALIZATIONS = ("Salesforce", "Cloud", "Data & AI", "Full Stack", "DevOps")


class Reportable(ABC):
    """Interface implemented by all reportable SkillBridge domain entities."""

    @abstractmethod
    def get_summary(self) -> str:
        """Return a human-readable single-line summary."""

    @abstractmethod
    def to_report_dict(self) -> dict[str, Any]:
        """Return a serializable dictionary representation for reporting."""


class Person(Reportable, ABC):
    """Abstract base class encapsulating shared person fields and validation."""

    def __init__(
        self,
        full_name: str,
        email: str,
        phone: Optional[str] = None,
        entity_id: Optional[int] = None,
    ) -> None:
        self._entity_id: Optional[int] = entity_id
        self.full_name = full_name
        self.email = email
        self.phone = phone

    @property
    def entity_id(self) -> Optional[int]:
        return self._entity_id

    @entity_id.setter
    def entity_id(self, value: Optional[int]) -> None:
        if value is not None and value <= 0:
            raise ValidationError("Entity ID must be a positive integer.")
        self._entity_id = value

    @property
    def full_name(self) -> str:
        return self._full_name

    @full_name.setter
    def full_name(self, value: str) -> None:
        cleaned = (value or "").strip()
        if not cleaned:
            raise ValidationError("Full name cannot be empty.")
        self._full_name = cleaned

    @property
    def email(self) -> str:
        return self._email

    @email.setter
    def email(self, value: str) -> None:
        cleaned = (value or "").strip().lower()
        if not EMAIL_PATTERN.match(cleaned):
            raise ValidationError(f"Invalid email format: {value!r}")
        self._email = cleaned

    @property
    def phone(self) -> Optional[str]:
        return self._phone

    @phone.setter
    def phone(self, value: Optional[str]) -> None:
        self._phone = value.strip() if value and value.strip() else None

    @abstractmethod
    def role_info(self) -> str:
        """Return polymorphic role-specific label."""

    def get_summary(self) -> str:
        id_tag = f"#{self._entity_id}" if self._entity_id else "#NEW"
        return f"[{self.role_info()}] {id_tag} {self._full_name} <{self._email}>"


class Student(Person):
    """Student subclass with encapsulation and polymorphic method overrides."""

    def __init__(
        self,
        full_name: str,
        email: str,
        phone: Optional[str] = None,
        city: Optional[str] = None,
        date_of_birth: Optional[str] = None,
        education_level: str = "Graduate",
        status: str = "Active",
        entity_id: Optional[int] = None,
    ) -> None:
        super().__init__(full_name=full_name, email=email, phone=phone, entity_id=entity_id)
        self.city = city
        self.date_of_birth = date_of_birth
        self.education_level = education_level
        self.status = status

    @property
    def city(self) -> Optional[str]:
        return self._city

    @city.setter
    def city(self, value: Optional[str]) -> None:
        self._city = value.strip() if value and value.strip() else None

    @property
    def date_of_birth(self) -> Optional[str]:
        return self._date_of_birth

    @date_of_birth.setter
    def date_of_birth(self, value: Optional[str]) -> None:
        self._date_of_birth = value.strip() if value and value.strip() else None

    @property
    def education_level(self) -> str:
        return self._education_level

    @education_level.setter
    def education_level(self, value: str) -> None:
        if value not in VALID_EDUCATION_LEVELS:
            raise ValidationError(
                f"Education level must be one of {VALID_EDUCATION_LEVELS}, got {value!r}."
            )
        self._education_level = value

    @property
    def status(self) -> str:
        return self._status

    @status.setter
    def status(self, value: str) -> None:
        if value not in VALID_STUDENT_STATUSES:
            raise ValidationError(
                f"Student status must be one of {VALID_STUDENT_STATUSES}, got {value!r}."
            )
        self._status = value

    def role_info(self) -> str:
        return "Student"

    def get_summary(self) -> str:
        city_label = self._city or "N/A"
        return f"{super().get_summary()} | City: {city_label} | {self._education_level} | Status: {self._status}"

    def to_report_dict(self) -> dict[str, Any]:
        return {
            "role": self.role_info(),
            "id": self._entity_id,
            "full_name": self._full_name,
            "email": self._email,
            "phone": self._phone,
            "city": self._city,
            "education_level": self._education_level,
            "status": self._status,
        }


class Trainer(Person):
    """Trainer subclass with encapsulation and polymorphic method overrides."""

    def __init__(
        self,
        full_name: str,
        email: str,
        specialization: str = "Salesforce",
        experience_years: int = 0,
        phone: Optional[str] = None,
        is_active: bool = True,
        entity_id: Optional[int] = None,
    ) -> None:
        super().__init__(full_name=full_name, email=email, phone=phone, entity_id=entity_id)
        self.specialization = specialization
        self.experience_years = experience_years
        self.is_active = is_active

    @property
    def specialization(self) -> str:
        return self._specialization

    @specialization.setter
    def specialization(self, value: str) -> None:
        if value not in VALID_SPECIALIZATIONS:
            raise ValidationError(
                f"Specialization must be one of {VALID_SPECIALIZATIONS}, got {value!r}."
            )
        self._specialization = value

    @property
    def experience_years(self) -> int:
        return self._experience_years

    @experience_years.setter
    def experience_years(self, value: int) -> None:
        if int(value) < 0:
            raise ValidationError("Experience years cannot be negative.")
        self._experience_years = int(value)

    @property
    def is_active(self) -> bool:
        return self._is_active

    @is_active.setter
    def is_active(self, value: bool) -> None:
        self._is_active = bool(value)

    def role_info(self) -> str:
        return "Trainer"

    def get_summary(self) -> str:
        state = "Active" if self._is_active else "Inactive"
        return (
            f"{super().get_summary()} | Spec: {self._specialization} "
            f"| Exp: {self._experience_years} yrs | {state}"
        )

    def to_report_dict(self) -> dict[str, Any]:
        return {
            "role": self.role_info(),
            "id": self._entity_id,
            "full_name": self._full_name,
            "email": self._email,
            "phone": self._phone,
            "specialization": self._specialization,
            "experience_years": self._experience_years,
            "is_active": self._is_active,
        }
