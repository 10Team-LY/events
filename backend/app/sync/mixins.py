from django.db import transaction
from rest_framework import status
from rest_framework.response import Response

from .idempotency import check_idempotency, record_idempotency
from .envelope import build_mutation_envelope
from .serializers import SyncRegistry
from .models import ChangeLog
from .service import record_change, get_current_cursor


class MutationEnvelopeMixin:
    """
    DRF ViewSet mixin that:
    1. Checks Idempotency-Key on mutations and returns cached responses if present.
    2. Increments instance.version and records ChangeLog entry on create/update/destroy.
    3. Calls self.perform_create / self.perform_update / self.perform_destroy cleanly.
    4. Returns standard single-trip mutation envelope { data, changes, deleted, cursor }.
    5. Caches the response in IdempotencyRecord if Idempotency-Key was provided.
    """

    def dispatch(self, request, *args, **kwargs):
        if request.method in ('POST', 'PUT', 'PATCH', 'DELETE'):
            cached_response = check_idempotency(request)
            if cached_response:
                return cached_response
        return super().dispatch(request, *args, **kwargs)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        with transaction.atomic():
            self.perform_create(serializer)
            instance = serializer.instance
            entity_name = SyncRegistry.get_entity_name(instance)
            parent_event_id = getattr(instance, 'event_id', None)

            if entity_name:
                record_change(
                    entity=entity_name,
                    object_id=instance.id,
                    op=ChangeLog.Operation.UPSERT,
                    version=getattr(instance, 'version', 1),
                    parent_event_id=parent_event_id,
                )

            changes = {}
            if entity_name:
                changes[entity_name] = SyncRegistry.serialize_instances(
                    entity_name, [instance], user=request.user
                )
            if parent_event_id:
                from events.models import Event
                ev = Event.objects.filter(id=parent_event_id).first()
                if ev:
                    changes['events'] = SyncRegistry.serialize_instances('events', [ev], user=request.user)

            envelope = build_mutation_envelope(
                data=serializer.data,
                changes=changes,
                deleted={},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_201_CREATED, envelope)
            headers = self.get_success_headers(serializer.data)
            return Response(envelope, status=status.HTTP_201_CREATED, headers=headers)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)

        with transaction.atomic():
            if hasattr(instance, 'version'):
                instance.version = (getattr(instance, 'version', 0) or 1) + 1
            self.perform_update(serializer)
            updated_instance = serializer.instance
            if hasattr(updated_instance, 'version'):
                updated_instance.save(update_fields=['version'])

            entity_name = SyncRegistry.get_entity_name(updated_instance)
            parent_event_id = getattr(updated_instance, 'event_id', None)

            if entity_name:
                record_change(
                    entity=entity_name,
                    object_id=updated_instance.id,
                    op=ChangeLog.Operation.UPSERT,
                    version=getattr(updated_instance, 'version', 1),
                    parent_event_id=parent_event_id,
                )

            changes = {}
            if entity_name:
                changes[entity_name] = SyncRegistry.serialize_instances(
                    entity_name, [updated_instance], user=request.user
                )
            if parent_event_id:
                from events.models import Event
                ev = Event.objects.filter(id=parent_event_id).first()
                if ev:
                    changes['events'] = SyncRegistry.serialize_instances('events', [ev], user=request.user)

            envelope = build_mutation_envelope(
                data=serializer.data,
                changes=changes,
                deleted={},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        instance_id = instance.id
        entity_name = SyncRegistry.get_entity_name(instance)
        parent_event_id = getattr(instance, 'event_id', None)

        with transaction.atomic():
            if entity_name:
                record_change(
                    entity=entity_name,
                    object_id=instance_id,
                    op=ChangeLog.Operation.DELETE,
                    version=getattr(instance, 'version', 1),
                    parent_event_id=parent_event_id,
                )
            self.perform_destroy(instance)

            changes = {}
            if parent_event_id:
                from events.models import Event
                ev = Event.objects.filter(id=parent_event_id).first()
                if ev:
                    changes['events'] = SyncRegistry.serialize_instances('events', [ev], user=request.user)

            envelope = build_mutation_envelope(
                data={'id': instance_id, 'deleted': True},
                changes=changes,
                deleted={entity_name: [instance_id]} if entity_name else {},
                cursor=get_current_cursor(),
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)
