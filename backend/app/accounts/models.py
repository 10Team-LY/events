from django.contrib.auth.models import AbstractUser
from django.db import models


class User(AbstractUser):
    """
    Custom user model with role-based access.

    Hierarchy:
      ADMIN     -> platform owner. Creates Organizer accounts.
      ORGANIZER -> event planner / client. Creates Staff (gate) accounts,
                   creates Events, manages Guests.
      STAFF     -> gate check-in crew, mobile app only. Belongs to exactly
                   one Organizer (the one who created them).
    """

    class Role(models.TextChoices):
        ADMIN = 'admin', 'Admin'
        ORGANIZER = 'organizer', 'Organizer'
        STAFF = 'staff', 'Gate Staff'

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.ORGANIZER,
    )
    phone_number = models.CharField(max_length=20, blank=True)

    # For STAFF users: which Organizer created/owns this gate account.
    # Null for ADMIN and ORGANIZER users.
    created_by = models.ForeignKey(
        'self',
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='created_accounts',
        help_text="The Organizer who created this account (used for Staff accounts).",
    )

    class Meta:
        db_table = 'accounts_user'

    def __str__(self):
        return f"{self.username} ({self.role})"

    @property
    def is_admin_role(self):
        return self.role == self.Role.ADMIN

    @property
    def is_organizer_role(self):
        return self.role == self.Role.ORGANIZER

    @property
    def is_staff_role(self):
        return self.role == self.Role.STAFF