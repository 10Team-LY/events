from django.contrib.auth.models import AbstractUser
from django.db import models
from django.utils import timezone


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


class OTPVerification(models.Model):
    class Purpose(models.TextChoices):
        EMAIL_VERIFY = 'EMAIL_VERIFY', 'Email Verification'
        PHONE_VERIFY = 'PHONE_VERIFY', 'Phone Verification'
        PASSWORD_RESET = 'PASSWORD_RESET', 'Password Reset'
        LOGIN_OTP = 'LOGIN_OTP', 'Login OTP'

    identifier = models.CharField(max_length=255, help_text="Email or Phone Number")
    otp_code = models.CharField(max_length=6)
    purpose = models.CharField(max_length=20, choices=Purpose.choices)
    is_used = models.BooleanField(default=False)
    expires_at = models.DateTimeField()
    attempts = models.IntegerField(default=0)
    max_attempts = models.IntegerField(default=5)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'accounts_otpverification'
        indexes = [
            models.Index(fields=['identifier', 'purpose']),
        ]

    def __str__(self):
        return f"{self.identifier} - {self.purpose}"

    def is_valid(self):
        if self.is_used:
            return False
        if timezone.now() > self.expires_at:
            return False
        return True

    def increment_attempts(self):
        self.attempts += 1
        if self.attempts >= self.max_attempts:
            self.is_used = True
        self.save(update_fields=['attempts', 'is_used'])