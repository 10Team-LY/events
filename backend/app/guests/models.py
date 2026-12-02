from django.conf import settings
from django.db import models
from events.text_utils import normalize_arabic_text, normalize_phone_number


class GuestGroup(models.Model):
    name = models.CharField(max_length=100)
    color = models.CharField(max_length=30, default='amber')
    description = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='created_guest_groups',
    )

    class Meta:
        db_table = 'guests_guestgroup'
        ordering = ['name']
        constraints = [
            models.UniqueConstraint(
                fields=['name'],
                name='unique_tenant_guest_group_name',
            ),
        ]

    def __str__(self):
        return self.name

    @property
    def member_count(self):
        if hasattr(self, '_member_count'):
            return self._member_count
        return self.guests.filter(is_active=True).count()

    @member_count.setter
    def member_count(self, value):
        self._member_count = value


class Guest(models.Model):
    name = models.CharField(max_length=150)
    name_normalized = models.CharField(max_length=150, blank=True, db_index=True)
    phone = models.CharField(max_length=20, db_index=True)
    email = models.EmailField(blank=True, default='', db_index=True)
    default_companions = models.PositiveIntegerField(default=0)
    notes = models.TextField(blank=True)
    do_not_message = models.BooleanField(default=False, db_index=True)
    opted_out_at = models.DateTimeField(null=True, blank=True)
    is_active = models.BooleanField(default=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    version = models.PositiveIntegerField(default=1)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='created_directory_guests',
    )
    groups = models.ManyToManyField(
        GuestGroup,
        through='GuestGroupMembership',
        related_name='guests',
        blank=True,
    )

    class Meta:
        db_table = 'guests_guest'
        ordering = ['name']
        constraints = [
            models.UniqueConstraint(
                fields=['phone'],
                condition=models.Q(phone__gt=''),
                name='unique_tenant_guest_phone',
            ),
            models.UniqueConstraint(
                fields=['email'],
                condition=models.Q(email__gt=''),
                name='unique_tenant_guest_email',
            ),
        ]

    def __str__(self):
        return f"{self.name} ({self.phone})"

    def save(self, *args, **kwargs):
        self.name_normalized = normalize_arabic_text(self.name)
        if self.phone:
            normalized_phone = normalize_phone_number(self.phone)
            if normalized_phone:
                self.phone = normalized_phone
        if self.email:
            self.email = self.email.strip().lower()
        super().save(*args, **kwargs)


class GuestGroupMembership(models.Model):
    guest = models.ForeignKey(
        Guest,
        on_delete=models.CASCADE,
        related_name='group_memberships',
    )
    group = models.ForeignKey(
        GuestGroup,
        on_delete=models.CASCADE,
        related_name='memberships',
    )
    added_at = models.DateTimeField(auto_now_add=True)
    version = models.PositiveIntegerField(default=1)

    class Meta:
        db_table = 'guests_guestgroupmembership'
        ordering = ['-added_at']
        constraints = [
            models.UniqueConstraint(
                fields=['guest', 'group'],
                name='unique_guest_group_membership',
            ),
        ]

    def __str__(self):
        return f"{self.guest.name} in {self.group.name}"
