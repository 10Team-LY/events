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
        OWNER = 'owner', 'Owner'
        STAFF = 'staff', 'Gate Staff'

    class StaffDefaultRole(models.TextChoices):
        GATE_SCANNER = 'gate_scanner', 'Gate Scanner'
        RECEPTION = 'reception', 'Reception'
        USHER = 'usher', 'Usher'
        SUPERVISOR = 'supervisor', 'Supervisor'

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.ORGANIZER,
    )
    default_role = models.CharField(
        max_length=50,
        choices=StaffDefaultRole.choices,
        default=StaffDefaultRole.GATE_SCANNER,
        blank=True,
    )
    phone_number = models.CharField(max_length=20, blank=True)
    full_name = models.CharField(max_length=150, blank=True)
    must_change_password = models.BooleanField(
        default=False,
        help_text="Requires user to change their password on first login.",
    )
    temp_password_expires_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="Expiry timestamp for temporary passwords.",
    )
    disabled_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="Timestamp when the staff account was deactivated.",
    )
    invited_at = models.DateTimeField(
        null=True,
        blank=True,
        help_text="Timestamp when the staff account was created/invited.",
    )
    token_version = models.PositiveIntegerField(
        default=1,
        help_text="Incremented on password change, reset, or deactivation to invalidate older JWTs.",
    )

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
        constraints = [
            models.UniqueConstraint(
                fields=['phone_number'],
                condition=models.Q(role='staff', phone_number__gt=''),
                name='unique_tenant_staff_phone',
            ),
            models.UniqueConstraint(
                fields=['email'],
                condition=models.Q(role='staff', email__gt=''),
                name='unique_tenant_staff_email',
            ),
        ]

    def save(self, *args, **kwargs):
        if self.full_name and not (self.first_name or self.last_name):
            parts = self.full_name.strip().split(maxsplit=1)
            self.first_name = parts[0]
            self.last_name = parts[1] if len(parts) > 1 else ''
        elif (self.first_name or self.last_name) and not self.full_name:
            self.full_name = f"{self.first_name} {self.last_name}".strip()
        super().save(*args, **kwargs)

    @property
    def derived_status(self):
        if not self.is_active:
            return 'disabled'
        if self.last_login is None:
            return 'invited'
        return 'active'

    def __str__(self):
        return f"{self.username} ({self.role})"

    @property
    def is_admin_role(self):
        return self.role == self.Role.ADMIN

    @property
    def is_organizer_role(self):
        return self.role in (self.Role.ORGANIZER, self.Role.OWNER)

    @property
    def is_owner_role(self):
        return self.role in (self.Role.ORGANIZER, self.Role.OWNER, self.Role.ADMIN)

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
