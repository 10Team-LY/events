from django.core.files.storage import default_storage
from django.db import connection, transaction
from django.db.models.signals import post_delete, pre_delete
from django.dispatch import receiver
from django_tenants.utils import get_public_schema_name, schema_context

from events.models import Event, EventGuest, EventPass
from tenants.models import MessagingDeliveryIndex

from .models import InvitationCardAsset, InvitationOutbox


def _safe_delete_file(file_path: str) -> None:
    if not file_path:
        return
    try:
        if default_storage.exists(file_path):
            default_storage.delete(file_path)
    except Exception:
        pass


def _safe_delete_many(paths: list[str]) -> None:
    for path in paths:
        _safe_delete_file(path)


@receiver(post_delete, sender=InvitationCardAsset)
def delete_asset_file_on_record_delete(sender, instance, **kwargs):
    path = instance.file_path
    if path:
        transaction.on_commit(lambda p=path: _safe_delete_file(p))


@receiver(pre_delete, sender=Event)
def cleanup_event_card_files_on_event_delete(sender, instance, **kwargs):
    paths = list(
        InvitationCardAsset.objects.filter(event_id=instance.pk).values_list('file_path', flat=True)
    )
    outbox_ids = list(
        InvitationOutbox.objects.filter(event_id=instance.pk).values_list('id', flat=True)
    )
    schema_name = connection.schema_name

    def _cleanup():
        if paths:
            _safe_delete_many(paths)
        if outbox_ids:
            try:
                with schema_context(get_public_schema_name()):
                    MessagingDeliveryIndex.objects.filter(
                        schema_name=schema_name,
                        outbox_id__in=outbox_ids,
                    ).delete()
            except Exception:
                pass

    if paths or outbox_ids:
        transaction.on_commit(_cleanup)


@receiver(pre_delete, sender=EventGuest)
def cleanup_guest_card_files_on_guest_delete(sender, instance, **kwargs):
    paths = list(
        InvitationCardAsset.objects.filter(event_guest_id=instance.pk).values_list('file_path', flat=True)
    )
    if paths:
        transaction.on_commit(lambda ps=paths: _safe_delete_many(ps))


@receiver(pre_delete, sender=EventPass)
def cleanup_pass_card_files_on_pass_delete(sender, instance, **kwargs):
    paths = list(
        InvitationCardAsset.objects.filter(event_pass_id=instance.pk).values_list('file_path', flat=True)
    )
    if paths:
        transaction.on_commit(lambda ps=paths: _safe_delete_many(ps))
