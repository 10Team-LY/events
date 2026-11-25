from django.contrib import admin
from .models import Venue, Event, Table, Guest, CheckInLog, Task, StaffShift, EventStaff


@admin.register(Venue)
class VenueAdmin(admin.ModelAdmin):
    list_display = ('name', 'city', 'address', 'capacity', 'is_active', 'created_at')
    list_filter = ('is_active', 'city')
    search_fields = ('name', 'address', 'city')


@admin.register(Event)
class EventAdmin(admin.ModelAdmin):
    list_display = ('title', 'organizer', 'date', 'status', 'venue', 'venue_name', 'is_active')
    list_filter = ('status', 'is_active')
    search_fields = ('title', 'venue_name')


@admin.register(Table)
class TableAdmin(admin.ModelAdmin):
    list_display = ('table_number', 'name', 'shape', 'zone', 'event', 'capacity', 'seated_count')


@admin.register(Guest)
class GuestAdmin(admin.ModelAdmin):
    list_display = ('name', 'event', 'phone', 'table', 'seat_locked', 'rsvp_status', 'whatsapp_status', 'is_checked_in')
    list_filter = ('rsvp_status', 'whatsapp_status', 'is_checked_in', 'seat_locked', 'source')
    search_fields = ('name', 'phone', 'qr_token')


@admin.register(Task)
class TaskAdmin(admin.ModelAdmin):
    list_display = ('title', 'event', 'assigned_to', 'priority', 'due_date', 'is_completed')
    list_filter = ('priority', 'is_completed', 'event')
    search_fields = ('title', 'description')


@admin.register(StaffShift)
class StaffShiftAdmin(admin.ModelAdmin):
    list_display = ('staff', 'event', 'gate_name', 'start_time', 'end_time')
    list_filter = ('event', 'gate_name')
    search_fields = ('gate_name', 'instructions')


@admin.register(EventStaff)
class EventStaffAdmin(admin.ModelAdmin):
    list_display = ('staff', 'event', 'role', 'gate_name', 'created_at')
    list_filter = ('role', 'source')
    search_fields = ('staff__username', 'staff__first_name', 'staff__last_name', 'gate_name')


@admin.register(CheckInLog)
class CheckInLogAdmin(admin.ModelAdmin):
    list_display = ('guest', 'staff', 'companions_count', 'scanned_at', 'timestamp')
    list_filter = ('timestamp',)
    search_fields = ('idempotency_key', 'device_info')