from django.contrib import admin
from .models import SyncSequence, ChangeLog, IdempotencyRecord


@admin.register(SyncSequence)
class SyncSequenceAdmin(admin.ModelAdmin):
    list_display = ('id', 'current_seq', 'updated_at')
    readonly_fields = ('updated_at',)


@admin.register(ChangeLog)
class ChangeLogAdmin(admin.ModelAdmin):
    list_display = ('seq', 'entity', 'object_id', 'op', 'version', 'created_at')
    list_filter = ('entity', 'op')
    search_fields = ('entity', 'object_id')
    readonly_fields = ('seq', 'created_at')


@admin.register(IdempotencyRecord)
class IdempotencyRecordAdmin(admin.ModelAdmin):
    list_display = ('key', 'endpoint', 'response_status', 'created_at')
    search_fields = ('key', 'endpoint')
    readonly_fields = ('created_at',)

