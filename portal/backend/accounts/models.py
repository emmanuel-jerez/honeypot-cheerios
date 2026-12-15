from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    """A portal user. Every account has exactly one role (ADR 0003)."""

    class Role(models.TextChoices):
        PATIENT = "patient", "Patient"
        CLINICIAN = "clinician", "Clinician"
        ADMIN = "admin", "Admin"

    # New accounts get the least access; a person raises it on purpose.
    role = models.CharField(max_length=16, choices=Role.choices, default=Role.PATIENT)
