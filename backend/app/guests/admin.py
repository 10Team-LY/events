from django.contrib import admin
from .models import Guest, GuestGroup, GuestGroupMembership


class GuestGroupMembershipInline(admin.TabularInline):
    model = GuestGroupMembership
    extra = 1


@admin.register(Guest)
class DirectoryGuestAdmin(admin.ModelAdmin):
    list_display = ('name', 'phone', 'default_companions', 'is_active', 'created_at')
    list_filter = ('is_active',)
    search_fields = ('name', 'name_normalized', 'phone')
    inlines = [GuestGroupMembershipInline]


@admin.register(GuestGroup)
class GuestGroupAdmin(admin.ModelAdmin):
    list_display = ('name', 'color', 'created_at')
    search_fields = ('name', 'description')

