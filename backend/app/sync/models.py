from django.db import models


class SyncSequence(models.Model):
    """
    Per-tenant strictly monotonic sequence counter.
    Updated strictly under select_for_update() inside transaction
    so sequence order strictly matches commit order.
    """
    current_seq = models.BigIntegerField(default=0)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'sync_sequence'
        verbose_name = 'Sync Sequence'
        verbose_name_plural = 'Sync Sequence'

    def __str__(self):
        return f"Current Sequence: {self.current_seq}"


class ChangeLog(models.Model):
    """
    Tenant-schema change log recording upserts and deletes for synced entities.
    Ordered by monotonic sequence number.
    """
    class Operation(models.TextChoices):
        UPSERT = 'upsert', 'Upsert'
        DELETE = 'delete', 'Delete'

    entity = models.CharField(max_length=50, db_index=True)
    object_id = models.IntegerField(db_index=True)
    op = models.CharField(max_length=10, choices=Operation.choices, default=Operation.UPSERT)
    seq = models.BigIntegerField(unique=True, db_index=True)
    version = models.PositiveIntegerField(default=1)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'sync_changelog'
        ordering = ['seq']
        indexes = [
            models.Index(fields=['entity', 'object_id'], name='sync_cl_entity_obj_idx'),
            models.Index(fields=['created_at'], name='sync_cl_created_idx'),
        ]

    def __str__(self):
        return f"[{self.seq}] {self.entity}:{self.object_id} ({self.op}) v{self.version}"


class IdempotencyRecord(models.Model):
    """
    Tracks client write idempotency keys to prevent duplicate mutation execution.
    """
    key = models.CharField(max_length=128, unique=True, db_index=True)
    endpoint = models.CharField(max_length=255)
    request_hash = models.CharField(max_length=64, blank=True)
    response_status = models.IntegerField()
    response_data = models.JSONField()
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)

    class Meta:
        db_table = 'sync_idempotency_record'
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.key} -> {self.endpoint} ({self.response_status})"

