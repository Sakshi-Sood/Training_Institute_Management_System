"""Domain exceptions for SkillBridge Academy Part B."""


class SkillBridgeError(Exception):
    """Base domain exception for the Training Institute Management System."""


class ValidationError(SkillBridgeError):
    """Raised when input or business rule validation fails."""


class NotFoundError(SkillBridgeError):
    """Raised when a requested record ID does not exist."""


class DuplicateRecordError(SkillBridgeError):
    """Raised when a UNIQUE constraint is violated."""


class BatchFullError(SkillBridgeError):
    """Raised when attempting to enroll into a batch at max capacity."""


class TransactionRollbackError(SkillBridgeError):
    """Raised when an atomic multi-table transaction fails and rolls back."""
