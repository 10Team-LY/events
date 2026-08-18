from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import User


@admin.register(User)
class CustomUserAdmin(UserAdmin):
    list_display = ('username', 'email', 'role', 'phone_number', 'created_by', 'is_active')
    list_filter = ('role', 'is_active')
    fieldsets = UserAdmin.fieldsets + (
        ('Role & Ownership', {'fields': ('role', 'phone_number', 'created_by')}),
    )
    add_fieldsets = UserAdmin.add_fieldsets + (
        ('Role & Ownership', {'fields': ('role', 'phone_number', 'created_by')}),
    )