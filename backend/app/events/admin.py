from django.contrib import admin
from .models import Event, Table, Guest, CheckInLog


@admin.register(Event)
class EventAdmin(admin.ModelAdmin):
    list_display = ('title', 'organizer', 'date', 'venue_name', 'is_active')
    list_filter = ('is_active',)
    search_fields = ('title', 'venue_name')


@admin.register(Table)
class TableAdmin(admin.ModelAdmin):
    list_display = ('table_number', 'event', 'capacity', 'seated_count')


@admin.register(Guest)
class GuestAdmin(admin.ModelAdmin):
    list_display = ('name', 'event', 'phone', 'table', 'is_confirmed', 'is_checked_in')
    list_filter = ('is_confirmed', 'is_checked_in')
    search_fields = ('name', 'phone', 'qr_token')


@admin.register(CheckInLog)
class CheckInLogAdmin(admin.ModelAdmin):
    list_display = ('guest', 'staff', 'companions_count', 'timestamp')
    list_filter = ('timestamp',)