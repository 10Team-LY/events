import csv
import uuid
from django.db import transaction
from django.db.models import Count, Q
from django.http import HttpResponse
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import permissions, status, viewsets
from rest_framework.decorators import action
from rest_framework.pagination import PageNumberPagination
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import Event, EventGuest, EventStatus, WhatsAppStatus, GuestSource
from events.permissions import _owning_organizer_id
from events.text_utils import normalize_arabic_text, normalize_phone_number
from .models import Guest, GuestGroup, GuestGroupMembership
from .serializers import (
    GuestGroupSerializer,
    DirectoryGuestSerializer,
)

from sync.mixins import MutationEnvelopeMixin
from sync.envelope import create_mutation_envelope_for_instances, build_mutation_envelope
from sync.idempotency import check_idempotency, record_idempotency
from sync.bulk import validate_bulk_ids


class StandardResultsSetPagination(PageNumberPagination):
    page_size = 50
    page_size_query_param = 'page_size'
    max_page_size = 200


class IsOrganizerOrOwnerOnly(permissions.BasePermission):
    """Staff are completely blocked from the global directory."""
    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        return bool(user.is_organizer_role or user.is_owner_role or user.is_admin_role)


class GuestViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    """
    CRUD for the Global Directory Contacts.
    Accessible only to Organizers and Owners (403 for Staff).
    """
    serializer_class = DirectoryGuestSerializer
    permission_classes = [IsOrganizerOrOwnerOnly]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        qs = Guest.objects.annotate(
            events_count=Count('event_attendances', distinct=True)
        ).prefetch_related('groups')

        search = self.request.query_params.get('search')
        if search and search.strip():
            term = search.strip()
            norm = normalize_arabic_text(term)
            qs = qs.filter(
                Q(name__icontains=term) |
                Q(name_normalized__icontains=norm) |
                Q(phone__icontains=term) |
                Q(email__icontains=term)
            )

        group_id = self.request.query_params.get('group')
        if group_id:
            try:
                gid = int(group_id)
                qs = qs.filter(groups__id=gid)
            except (ValueError, TypeError):
                pass

        is_active = self.request.query_params.get('is_active')
        if is_active is not None:
            if str(is_active).lower() in ('false', '0'):
                qs = qs.filter(is_active=False)
            elif str(is_active).lower() in ('true', '1'):
                qs = qs.filter(is_active=True)
        else:
            # Default to active contacts
            qs = qs.filter(is_active=True)

        ordering = self.request.query_params.get('ordering', 'name')
        if ordering in ('name', '-name', 'created_at', '-created_at', 'updated_at', '-updated_at'):
            qs = qs.order_by(ordering)
        else:
            qs = qs.order_by('name')

        return qs

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        with transaction.atomic():
            self.perform_create(serializer)
            guest = serializer.instance
            guest.version = (getattr(guest, 'version', 0) or 1)
            guest.save(update_fields=['version'])

            # Collect created memberships and update affected groups
            memberships = list(GuestGroupMembership.objects.filter(guest=guest))
            touched_groups = list(GuestGroup.objects.filter(memberships__guest=guest).distinct())
            for g in touched_groups:
                g.member_count = g.guests.filter(is_active=True).count()
                g.version = (g.version or 1) + 1
                g.save(update_fields=['version', 'updated_at'])

            upserted = [guest] + memberships + touched_groups
            envelope = create_mutation_envelope_for_instances(
                data=serializer.data,
                upserted_instances=upserted,
                user=request.user,
            )
            record_idempotency(request, status.HTTP_201_CREATED, envelope)
            headers = self.get_success_headers(serializer.data)
            return Response(envelope, status=status.HTTP_201_CREATED, headers=headers)

    def perform_create(self, serializer):
        user = self.request.user if self.request.user.is_authenticated else None
        serializer.save(created_by=user)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop('partial', False)
        instance = self.get_object()
        old_group_ids = set(instance.group_memberships.values_list('group_id', flat=True))
        old_membership_ids = set(instance.group_memberships.values_list('id', flat=True))
        old_do_not_message = instance.do_not_message

        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)

        with transaction.atomic():
            if hasattr(instance, 'version'):
                instance.version = (getattr(instance, 'version', 0) or 1) + 1
            self.perform_update(serializer)
            updated_guest = serializer.instance
            if hasattr(updated_guest, 'version'):
                updated_guest.save(update_fields=['version'])

            propagated_event_guests = []
            if updated_guest.do_not_message != old_do_not_message:
                now_ts = timezone.now()
                match_q = Q(guest=updated_guest)
                if updated_guest.phone:
                    match_q = match_q | Q(snapshot_phone=updated_guest.phone)
                matching_eg = list(
                    EventGuest.objects.filter(
                        match_q,
                        event__status__in=[
                            EventStatus.DRAFT,
                            EventStatus.UPCOMING,
                            EventStatus.LIVE,
                        ],
                    )
                )
                for eg in matching_eg:
                    eg.do_not_message = updated_guest.do_not_message
                    eg.opted_out_at = (updated_guest.opted_out_at or now_ts) if updated_guest.do_not_message else None
                    eg.version = (getattr(eg, 'version', 0) or 1) + 1
                    eg.save(update_fields=['do_not_message', 'opted_out_at', 'version', 'updated_at'])
                    propagated_event_guests.append(eg)

            # Current memberships after update
            current_memberships = list(GuestGroupMembership.objects.filter(guest=updated_guest))
            current_membership_ids = {m.id for m in current_memberships}
            deleted_membership_ids = list(old_membership_ids - current_membership_ids)

            # Touched groups (both newly added and removed)
            new_group_ids = {m.group_id for m in current_memberships}
            all_touched_group_ids = old_group_ids | new_group_ids
            touched_groups = list(GuestGroup.objects.filter(id__in=all_touched_group_ids))
            for g in touched_groups:
                g.member_count = g.guests.filter(is_active=True).count()
                g.version = (g.version or 1) + 1
                g.save(update_fields=['version', 'updated_at'])

            upserted = [updated_guest] + current_memberships + touched_groups + propagated_event_guests
            deleted_entities = {'guest_group_memberships': deleted_membership_ids} if deleted_membership_ids else None

            envelope = create_mutation_envelope_for_instances(
                data=serializer.data,
                upserted_instances=upserted,
                deleted_entities=deleted_entities,
                user=request.user,
            )
            record_idempotency(request, status.HTTP_200_OK, envelope)
            return Response(envelope, status=status.HTTP_200_OK)

    def perform_update(self, serializer):
        instance = self.get_object()
        old_name = instance.name
        old_phone = instance.phone

        updated_guest = serializer.save()

        # Propagate to uninvited upcoming events
        name_changed = updated_guest.name != old_name
        phone_changed = updated_guest.phone != old_phone

        if name_changed or phone_changed:
            upcoming_uninvited_qs = EventGuest.objects.filter(
                guest=updated_guest,
                event__status=EventStatus.UPCOMING,
                whatsapp_status=WhatsAppStatus.NOT_SENT,
            )
            update_fields = {}
            if name_changed:
                update_fields['snapshot_name'] = updated_guest.name
            if phone_changed:
                update_fields['snapshot_phone'] = updated_guest.phone

            if update_fields:
                upcoming_uninvited_qs.update(**update_fields)

    def destroy(self, request, *args, **kwargs):
        guest = self.get_object()
        guest_id = guest.id
        upcoming_count = EventGuest.objects.filter(guest=guest, event__status=EventStatus.UPCOMING).count()
        membership_ids = list(guest.group_memberships.values_list('id', flat=True))
        touched_group_ids = list(guest.group_memberships.values_list('group_id', flat=True))

        with transaction.atomic():
            guest.delete()
            touched_groups = list(GuestGroup.objects.filter(id__in=touched_group_ids))
            for g in touched_groups:
                g.member_count = g.guests.filter(is_active=True).count()
                g.version = (g.version or 1) + 1
                g.save(update_fields=['version', 'updated_at'])

        deleted_entities = {'guests': [guest_id]}
        if membership_ids:
            deleted_entities['guest_group_memberships'] = membership_ids

        resp_data = {'id': guest_id, 'deleted': True}
        if upcoming_count > 0:
            resp_data['warning'] = f"Guest was linked to {upcoming_count} upcoming event(s). Event attendance records preserved."

        envelope = create_mutation_envelope_for_instances(
            data=resp_data,
            upserted_instances=touched_groups,
            deleted_entities=deleted_entities,
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Atomically deletes multiple directory guests scoped to the active tenant.
        Event attendance records for past and upcoming events are preserved as snapshots.
        Touched guest groups have member counts updated and versions incremented.
        Returns a single-trip mutation envelope with deleted guests and updated groups.
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        valid_guests = list(Guest.objects.filter(id__in=clean_ids))
        if not valid_guests:
            return Response({
                "deleted_count": 0,
                "deleted_ids": [],
            }, status=status.HTTP_200_OK)

        valid_ids = [g.id for g in valid_guests]
        upcoming_count = EventGuest.objects.filter(
            guest_id__in=valid_ids,
            event__status=EventStatus.UPCOMING,
        ).count()

        membership_ids = list(
            GuestGroupMembership.objects.filter(guest_id__in=valid_ids).values_list('id', flat=True)
        )
        touched_group_ids = list(
            GuestGroupMembership.objects.filter(guest_id__in=valid_ids).values_list('group_id', flat=True)
        )

        with transaction.atomic():
            # Bulk delete guests (EventGuest snapshots retained via SET_NULL)
            Guest.objects.filter(id__in=valid_ids).delete()

            # Recalculate member counts & increment versions for touched groups
            touched_groups = list(GuestGroup.objects.filter(id__in=touched_group_ids))
            for g in touched_groups:
                g.member_count = g.guests.filter(is_active=True).count()
                g.version = (g.version or 1) + 1
                g.save(update_fields=['version', 'updated_at'])

        deleted_entities = {'guests': valid_ids}
        if membership_ids:
            deleted_entities['guest_group_memberships'] = membership_ids

        resp_data = {
            'deleted_count': len(valid_ids),
            'deleted_ids': valid_ids,
        }
        if upcoming_count > 0:
            resp_data['warning'] = f"{upcoming_count} upcoming event guest links preserved as snapshots."

        envelope = create_mutation_envelope_for_instances(
            data=resp_data,
            upserted_instances=touched_groups,
            deleted_entities=deleted_entities,
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class GuestGroupViewSet(MutationEnvelopeMixin, viewsets.ModelViewSet):
    """
    CRUD and member management for Guest Groups.
    Accessible only to Organizers and Owners (403 for Staff).
    """
    serializer_class = GuestGroupSerializer
    permission_classes = [IsOrganizerOrOwnerOnly]
    pagination_class = StandardResultsSetPagination

    def get_queryset(self):
        return GuestGroup.objects.annotate(
            member_count=Count('guests', filter=Q(guests__is_active=True), distinct=True)
        ).order_by('name')

    def perform_create(self, serializer):
        user = self.request.user if self.request.user.is_authenticated else None
        serializer.save(created_by=user)

    @action(detail=True, methods=['post'], url_path='add-members')
    def add_members(self, request, pk=None):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        group = self.get_object()
        guest_ids = request.data.get('guest_ids', [])
        if not isinstance(guest_ids, list):
            return Response({"guest_ids": ["Expected a list of guest IDs."]}, status=status.HTTP_400_BAD_REQUEST)

        valid_guests = Guest.objects.filter(id__in=guest_ids)
        added_count = 0
        created_memberships = []
        with transaction.atomic():
            for g in valid_guests:
                membership, created = GuestGroupMembership.objects.get_or_create(guest=g, group=group)
                if created:
                    added_count += 1
                    created_memberships.append(membership)
            group.version = (group.version or 1) + 1
            group.save(update_fields=['version', 'updated_at'])

        total_members = group.guests.filter(is_active=True).count()
        group.member_count = total_members
        envelope = create_mutation_envelope_for_instances(
            data={
                "added_count": added_count,
                "total_members": total_members,
            },
            upserted_instances=created_memberships + [group] + list(valid_guests),
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='remove-members')
    def remove_members(self, request, pk=None):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        group = self.get_object()
        guest_ids = request.data.get('guest_ids', [])
        if not isinstance(guest_ids, list):
            return Response({"guest_ids": ["Expected a list of guest IDs."]}, status=status.HTTP_400_BAD_REQUEST)

        with transaction.atomic():
            memberships_to_delete = list(GuestGroupMembership.objects.filter(
                group=group,
                guest_id__in=guest_ids,
            ))
            deleted_ids = [m.id for m in memberships_to_delete]
            if deleted_ids:
                GuestGroupMembership.objects.filter(id__in=deleted_ids).delete()
            group.version = (group.version or 1) + 1
            group.save(update_fields=['version', 'updated_at'])

        total_members = group.guests.filter(is_active=True).count()
        group.member_count = total_members
        touched_guests = list(Guest.objects.filter(id__in=guest_ids))
        envelope = create_mutation_envelope_for_instances(
            data={
                "removed_count": len(deleted_ids),
                "total_members": total_members,
            },
            upserted_instances=[group] + touched_guests,
            deleted_entities={'guest_group_memberships': deleted_ids} if deleted_ids else None,
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'], url_path='set-members')
    def set_members(self, request, pk=None):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        group = self.get_object()
        guest_ids = request.data.get('guest_ids', [])
        if not isinstance(guest_ids, list):
            return Response({"guest_ids": ["Expected a list of guest IDs."]}, status=status.HTTP_400_BAD_REQUEST)

        valid_guests = Guest.objects.filter(id__in=guest_ids)
        target_ids = set(valid_guests.values_list('id', flat=True))

        created_memberships = []
        deleted_ids = []
        with transaction.atomic():
            # Remove any current members not in target_ids
            to_delete = list(GuestGroupMembership.objects.filter(group=group).exclude(guest_id__in=target_ids))
            deleted_ids = [m.id for m in to_delete]
            if deleted_ids:
                GuestGroupMembership.objects.filter(id__in=deleted_ids).delete()

            # Add newly selected members
            current_ids = set(GuestGroupMembership.objects.filter(group=group).values_list('guest_id', flat=True))
            new_ids = target_ids - current_ids
            for gid in new_ids:
                m = GuestGroupMembership.objects.create(guest_id=gid, group=group)
                created_memberships.append(m)

            group.version = (group.version or 1) + 1
            group.save(update_fields=['version', 'updated_at'])

        total_members = group.guests.filter(is_active=True).count()
        group.member_count = total_members
        all_touched_ids = set(target_ids) | {m.guest_id for m in to_delete}
        touched_guests = list(Guest.objects.filter(id__in=all_touched_ids))
        envelope = create_mutation_envelope_for_instances(
            data={
                "total_members": total_members,
            },
            upserted_instances=created_memberships + [group] + touched_guests,
            deleted_entities={'guest_group_memberships': deleted_ids} if deleted_ids else None,
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)

    @action(detail=False, methods=['post'], url_path='bulk-delete')
    def bulk_delete(self, request):
        """
        Atomically deletes multiple guest groups scoped to active tenant.
        Deleting groups never deletes the contacts inside them.
        """
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        clean_ids, err_resp = validate_bulk_ids(request)
        if err_resp:
            return err_resp

        valid_groups = list(GuestGroup.objects.filter(id__in=clean_ids))
        if not valid_groups:
            return Response({
                "deleted_count": 0,
                "deleted_ids": [],
            }, status=status.HTTP_200_OK)

        valid_ids = [g.id for g in valid_groups]
        membership_ids = list(
            GuestGroupMembership.objects.filter(group_id__in=valid_ids).values_list('id', flat=True)
        )

        with transaction.atomic():
            GuestGroup.objects.filter(id__in=valid_ids).delete()

        deleted_entities = {'guest_groups': valid_ids}
        if membership_ids:
            deleted_entities['guest_group_memberships'] = membership_ids

        resp_data = {
            'deleted_count': len(valid_ids),
            'deleted_ids': valid_ids,
        }
        envelope = create_mutation_envelope_for_instances(
            data=resp_data,
            deleted_entities=deleted_entities,
            user=request.user,
        )
        record_idempotency(request, status.HTTP_200_OK, envelope)
        return Response(envelope, status=status.HTTP_200_OK)


class BulkCreateGuestsView(APIView):
    """
    POST /api/guests/bulk-create/
    Body:
    {
        "guests": [
            {"name": "...", "phone": "...", "default_companions": 0, "notes": "...", "group_ids": [1, 2]}
        ],
        "event_id": 12, // optional event assignment
        "group_ids": [1, 2], // optional fallback groups applied to all
        "on_duplicate": "skip" | "update"
    }
    """
    permission_classes = [IsOrganizerOrOwnerOnly]

    def post(self, request):
        cached_resp = check_idempotency(request)
        if cached_resp:
            return cached_resp

        user = request.user
        owning_id = _owning_organizer_id(user)

        guests_data = request.data.get('guests', [])
        if not isinstance(guests_data, list):
            return Response({"guests": ["Expected a list of guests."]}, status=status.HTTP_400_BAD_REQUEST)

        event_id = request.data.get('event_id')
        event = None
        if event_id:
            event = get_object_or_404(Event, pk=event_id, organizer_id=owning_id)

        default_group_ids = request.data.get('group_ids', [])
        on_duplicate = request.data.get('on_duplicate', 'skip')

        if not guests_data:
            envelope = build_mutation_envelope({
                "created_count": 0,
                "updated_count": 0,
                "duplicates_count": 0,
                "duplicates": [],
                "errors": [],
                "guests": [],
            })
            return Response(envelope, status=status.HTTP_200_OK)

        created_guests = []
        updated_guests = []
        created_memberships = []
        created_event_guests = []
        duplicates = []
        errors = []
        seen_in_batch = set()

        with transaction.atomic():
            for idx, item in enumerate(guests_data):
                if not isinstance(item, dict):
                    errors.append({"index": idx, "error": "Invalid item format."})
                    continue

                raw_name = (item.get('name') or '').strip()
                raw_phone = (item.get('phone') or '').strip()
                raw_email = (item.get('email') or '').strip().lower()
                default_comp = item.get('default_companions', item.get('allowed_companions', 0))
                notes = (item.get('notes') or '').strip()
                item_group_ids = item.get('group_ids', default_group_ids)

                if not raw_name:
                    errors.append({"index": idx, "phone": raw_phone, "error": "Guest name is required."})
                    continue
                if not raw_phone:
                    errors.append({"index": idx, "name": raw_name, "error": "Guest phone is required."})
                    continue

                phone = normalize_phone_number(raw_phone)
                if not phone:
                    phone = raw_phone

                if phone in seen_in_batch:
                    duplicates.append({"name": raw_name, "phone": phone})
                    continue
                seen_in_batch.add(phone)

                try:
                    comp_count = max(0, int(default_comp))
                except (ValueError, TypeError):
                    comp_count = 0

                existing_guest = Guest.objects.filter(phone=phone).first()
                if existing_guest:
                    if not existing_guest.is_active:
                        # Reactivate previously deleted contact
                        existing_guest.is_active = True
                        existing_guest.name = raw_name
                        existing_guest.default_companions = comp_count
                        if raw_email and not Guest.objects.filter(email__iexact=raw_email).exclude(pk=existing_guest.pk).exists():
                            existing_guest.email = raw_email
                        if notes:
                            existing_guest.notes = notes
                        existing_guest.version = (existing_guest.version or 1) + 1
                        existing_guest.save()

                        if item_group_ids:
                            for gid in item_group_ids:
                                m, m_created = GuestGroupMembership.objects.get_or_create(guest=existing_guest, group_id=gid)
                                if m_created:
                                    created_memberships.append(m)

                        created_guests.append(existing_guest)
                        active_guest = existing_guest
                    else:
                        duplicates.append({"name": raw_name, "phone": phone})
                        if on_duplicate == 'update':
                            existing_guest.name = raw_name
                            existing_guest.default_companions = comp_count
                            if raw_email and not Guest.objects.filter(email__iexact=raw_email).exclude(pk=existing_guest.pk).exists():
                                existing_guest.email = raw_email
                            if notes:
                                existing_guest.notes = notes
                            existing_guest.version = (existing_guest.version or 1) + 1
                            existing_guest.save()

                            if item_group_ids:
                                for gid in item_group_ids:
                                    m, m_created = GuestGroupMembership.objects.get_or_create(guest=existing_guest, group_id=gid)
                                    if m_created:
                                        created_memberships.append(m)

                            updated_guests.append(existing_guest)
                            active_guest = existing_guest
                        else:
                            active_guest = existing_guest
                else:
                    email_to_set = raw_email if (raw_email and not Guest.objects.filter(email__iexact=raw_email).exists()) else ''
                    new_guest = Guest.objects.create(
                        name=raw_name,
                        phone=phone,
                        email=email_to_set,
                        default_companions=comp_count,
                        notes=notes,
                        created_by=user,
                    )
                    if item_group_ids:
                        for gid in item_group_ids:
                            m, m_created = GuestGroupMembership.objects.get_or_create(guest=new_guest, group_id=gid)
                            if m_created:
                                created_memberships.append(m)
                    created_guests.append(new_guest)
                    active_guest = new_guest

                # If event_id provided, create EventGuest if not already present
                if event:
                    eg, eg_created = EventGuest.objects.get_or_create(
                        event=event,
                        guest=active_guest,
                        defaults={
                            'snapshot_name': active_guest.name,
                            'snapshot_phone': active_guest.phone,
                            'allowed_companions': active_guest.default_companions,
                            'do_not_message': bool(getattr(active_guest, 'do_not_message', False)),
                            'opted_out_at': getattr(active_guest, 'opted_out_at', None),
                            'source': GuestSource.MANUAL,
                        }
                    )
                    if eg_created:
                        created_event_guests.append(eg)

        # Update member counts for any touched groups
        touched_group_ids = {m.group_id for m in created_memberships}
        touched_groups = []
        if touched_group_ids:
            with transaction.atomic():
                touched_groups = list(GuestGroup.objects.filter(id__in=touched_group_ids))
                for g in touched_groups:
                    g.member_count = g.guests.filter(is_active=True).count()
                    g.version = (g.version or 1) + 1
                    g.save(update_fields=['version', 'updated_at'])

        all_processed = created_guests + updated_guests
        upserted = list(all_processed) + list(created_memberships) + list(touched_groups) + list(created_event_guests)

        envelope = create_mutation_envelope_for_instances(
            data={
                "created_count": len(created_guests),
                "updated_count": len(updated_guests),
                "duplicates_count": len(duplicates),
                "duplicates": duplicates,
                "errors": errors,
                "guests": DirectoryGuestSerializer(all_processed, many=True).data,
            },
            upserted_instances=upserted,
            user=request.user,
            parent_event_id=event.id if event else None,
        )
        res_status = status.HTTP_201_CREATED if created_guests else status.HTTP_200_OK
        record_idempotency(request, res_status, envelope)
        return Response(envelope, status=res_status)


class ExportGuestsView(APIView):
    """
    GET /api/guests/export/?search=&group=
    Streams directory contacts as CSV with formula sanitization.
    """
    permission_classes = [IsOrganizerOrOwnerOnly]

    def get(self, request):
        user = request.user

        # Rate limiting: 10 export requests per minute
        from django.core.cache import cache
        cache_key = f"export_dir_guests_{user.pk}"
        count = cache.get(cache_key, 0)
        if count >= 10:
            return Response(
                {"detail": "Too many export requests. Please wait a minute."},
                status=status.HTTP_429_TOO_MANY_REQUESTS,
            )
        cache.set(cache_key, count + 1, timeout=60)

        # If event is passed, forward to event export logic
        event_id = request.query_params.get('event')
        if event_id:
            from events.views import ExportEventGuestsView
            return ExportEventGuestsView().get(request)

        qs = Guest.objects.filter(is_active=True).prefetch_related('groups').order_by('name')

        search = request.query_params.get('search')
        if search and search.strip():
            term = search.strip()
            norm = normalize_arabic_text(term)
            qs = qs.filter(Q(name__icontains=term) | Q(name_normalized__icontains=norm) | Q(phone__icontains=term))

        group_id = request.query_params.get('group')
        if group_id:
            try:
                qs = qs.filter(groups__id=int(group_id))
            except (ValueError, TypeError):
                pass

        response = HttpResponse(content_type='text/csv; charset=utf-8')
        response['Content-Disposition'] = 'attachment; filename="guest_directory.csv"'
        response.write('\ufeff')  # UTF-8 BOM

        writer = csv.writer(response)
        writer.writerow(['Name', 'Phone', 'Default Companions', 'Groups', 'Notes', 'Created At'])

        def sanitize(val):
            if val is None:
                return ''
            s = str(val)
            if s and s[0] in ('=', '+', '-', '@'):
                return f"'{s}"
            return s

        for g in qs:
            groups_str = ', '.join([grp.name for grp in g.groups.all()])
            writer.writerow([
                sanitize(g.name),
                sanitize(g.phone),
                sanitize(g.default_companions),
                sanitize(groups_str),
                sanitize(g.notes),
                sanitize(g.created_at.strftime('%Y-%m-%d %H:%M') if g.created_at else ''),
            ])

        return response


class CopyFromEventGuestsView(APIView):
    """
    POST /api/guests/copy-from-event/
    Legacy adapter pointing to EventGuest.
    """
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        user = request.user
        owning_id = _owning_organizer_id(user)
        if not (user.is_organizer_role or user.is_owner_role or user.is_admin_role):
            return Response({"detail": "Only organizers or owners can copy guests."}, status=status.HTTP_403_FORBIDDEN)

        source_id = request.data.get('source_event')
        target_id = request.data.get('target_event')
        only_confirmed = bool(request.data.get('only_confirmed', False))

        if not source_id or not target_id:
            return Response({"detail": "source_event and target_event are required."}, status=status.HTTP_400_BAD_REQUEST)
        if source_id == target_id:
            return Response({"detail": "Source and target events must be different."}, status=status.HTTP_400_BAD_REQUEST)

        source_event = get_object_or_404(Event, id=source_id, organizer_id=owning_id)
        target_event = get_object_or_404(Event, id=target_id, organizer_id=owning_id)

        from events.models import RSVPStatus
        source_qs = EventGuest.objects.filter(event=source_event)
        if only_confirmed:
            source_qs = source_qs.filter(rsvp_status=RSVPStatus.CONFIRMED)

        total_source = source_qs.count()
        existing_target_phones = set(EventGuest.objects.filter(event=target_event).values_list('snapshot_phone', flat=True))

        copied = 0
        duplicates = 0
        new_guests = []
        seen_in_batch = set()

        with transaction.atomic():
            for g in source_qs:
                if g.phone in existing_target_phones or g.phone in seen_in_batch:
                    duplicates += 1
                    continue
                seen_in_batch.add(g.phone)
                new_guests.append(EventGuest(
                    event=target_event,
                    guest=g.guest,
                    snapshot_name=g.name,
                    snapshot_phone=g.phone,
                    allowed_companions=g.allowed_companions,
                    do_not_message=bool(
                        getattr(g, 'do_not_message', False)
                        or getattr(g.guest, 'do_not_message', False)
                    ),
                    opted_out_at=getattr(g, 'opted_out_at', None) or getattr(g.guest, 'opted_out_at', None),
                    confirmed_companions=0,
                    rsvp_status=RSVPStatus.PENDING,
                    source=GuestSource.PREVIOUS_EVENT,
                    table=None,
                    qr_token=uuid.uuid4(),
                    rsvp_token=uuid.uuid4(),
                ))
            created_instances = []
            if new_guests:
                created_instances = EventGuest.objects.bulk_create(new_guests)
                copied = len(created_instances)

            res_data = {
                "copied_count": copied,
                "duplicates_count": duplicates,
                "total_source": total_source,
            }
            if created_instances:
                from sync.envelope import create_mutation_envelope_for_instances
                envelope = create_mutation_envelope_for_instances(
                    data=res_data,
                    upserted_instances=list(created_instances),
                    user=request.user,
                    parent_event_id=target_event.id,
                )
                return Response(envelope, status=status.HTTP_200_OK)

        return Response(res_data, status=status.HTTP_200_OK)


from events.views import BulkActionGuestsView
