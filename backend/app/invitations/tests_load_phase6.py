import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.db import close_old_connections, transaction
from django.test import TransactionTestCase, override_settings
from django.utils import timezone
from django_tenants.test.cases import TenantTestCase
from django_tenants.utils import schema_context

from events.models import AccessMode, Event, EventGuest, EventPass, EventStatus, Venue
from events.pass_service import record_pass_entry
from invitations.assets_service import resolve_render_params
from invitations.message_composer import event_to_render_context
from invitations.messaging_service import create_or_launch_campaign, process_outbox_item
from invitations.models import InvitationDeliveryStatus, InvitationOutbox, TenantMessagingSettings
from invitations.renderer import PillowCardRenderer
from tenants.models import Client, Domain

User = get_user_model()


class Phase6LoadAndConcurrencyTests(TenantTestCase):
    @classmethod
    def setup_tenant(cls, tenant):
        tenant.auto_create_schema = True

    @override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False)
    def test_500_guest_campaign_and_50_concurrent_preview_renders(self):
        organizer = User.objects.create_user(username='load_org', password='pw', role='organizer')
        venue = Venue.objects.create(name='Load Hall', city='Tripoli', capacity=1000)
        TenantMessagingSettings.objects.create(provider='placeholder', daily_recipient_cap=1000)
        event = Event.objects.create(
            organizer=organizer,
            title='500 Guest Gala',
            date=timezone.now() + timedelta(days=5),
            venue=venue,
            access_mode=AccessMode.PERSONAL_INVITES,
            status=EventStatus.UPCOMING,
            invitation_config={'template_id': 'royal_navy'},
        )
        guests = [
            EventGuest(
                event=event,
                snapshot_name=f'Load Guest {i}',
                snapshot_phone=f'+21892888{i:04d}',
                qr_token=uuid.uuid4(),
                rsvp_token=uuid.uuid4(),
            )
            for i in range(500)
        ]
        EventGuest.objects.bulk_create(guests)

        with patch('invitations.messaging_service._schedule_outbox_delivery'):
            res = create_or_launch_campaign(
                event=event,
                user=organizer,
                action_mode='send_now',
                filter_mode='unsent',
                consent_accepted=True,
                defer_over_cap=False,
            )
        self.assertEqual(res['queued_count'], 500)
        outbox_ids = list(
            InvitationOutbox.objects.filter(
                event=event,
                status=InvitationDeliveryStatus.QUEUED,
            ).values_list('id', flat=True)
        )
        self.assertEqual(len(outbox_ids), 500)

        for oid in outbox_ids[:50]:
            self.assertEqual(process_outbox_item(str(oid), self.tenant.schema_name), InvitationDeliveryStatus.SENT)

        # 50 concurrent Pillow preview renders (CPU/thread-safe)
        renderer = PillowCardRenderer()
        tmpl_id, pal_id, fields, _ = resolve_render_params(event)
        base_ctx = event_to_render_context(event)

        def _render(i: int) -> int:
            return len(
                renderer.render_card(
                    tmpl_id,
                    pal_id,
                    fields,
                    base_ctx,
                    qr_payload=f'GFP1:{uuid.uuid4()}',
                    guest_name=f'Preview Guest {i}',
                    scale=0.5,
                )
            )

        with ThreadPoolExecutor(max_workers=10) as pool:
            sizes = list(pool.map(_render, range(50)))
        self.assertEqual(len(sizes), 50)
        self.assertTrue(all(s > 1000 for s in sizes))


class Phase6GateConcurrencyTests(TransactionTestCase):
    def test_20_concurrent_gate_pass_entries_conserve_exact_headcount(self):
        # TransactionTestCase commits DDL & rows so worker threads observe the schema cleanly
        bench_schema = 'tenant_gate_conc'
        with schema_context('public'):
            Client.objects.filter(schema_name=bench_schema).delete()
            t = Client(schema_name=bench_schema, name='Concurrent Gate')
            t.auto_create_schema = True
            t.save()
            Domain.objects.create(domain=f'{bench_schema}.localhost', tenant=t, is_primary=True)

        try:
            with schema_context(bench_schema):
                org = User.objects.create_user(username='gate_org', password='pw', role='organizer')
                venue = Venue.objects.create(name='Gate Arena', city='Tripoli', capacity=500)
                ev = Event.objects.create(
                    organizer=org,
                    title='Concurrent Pass Event',
                    date=timezone.now(),
                    venue=venue,
                    access_mode=AccessMode.EVENT_PASS,
                    status=EventStatus.LIVE,
                )
                epass = EventPass.objects.create(event=ev, label='Host', quota=100)
                payload = epass.qr_payload
                org_id = org.id

            def _scan(idx: int) -> bool:
                close_old_connections()
                try:
                    with schema_context(bench_schema):
                        with transaction.atomic():
                            u = User.objects.get(id=org_id)
                            out = record_pass_entry(
                                raw_token=payload,
                                user=u,
                                owning_organizer_id=org_id,
                                party_size=2,
                                idempotency_key=str(uuid.uuid4()),
                                gate_name=f'Gate-{idx}',
                            )
                            return out.ok
                finally:
                    close_old_connections()

            with ThreadPoolExecutor(max_workers=10) as pool:
                outcomes = list(pool.map(_scan, range(20)))
            self.assertEqual(sum(1 for o in outcomes if o), 20)

            with schema_context(bench_schema):
                epass.refresh_from_db()
                self.assertEqual(epass.entered_count, 40)
        finally:
            with schema_context('public'):
                Client.objects.filter(schema_name=bench_schema).delete()
