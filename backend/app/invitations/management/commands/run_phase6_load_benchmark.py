import json
import math
import time
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.db import close_old_connections, transaction
from django.test import override_settings
from django.utils import timezone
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


def _percentile(samples: list[float], pct: float) -> float:
    if not samples:
        return 0.0
    ordered = sorted(samples)
    idx = min(len(ordered) - 1, max(0, math.ceil((pct / 100.0) * len(ordered)) - 1))
    return round(ordered[idx], 2)


def run_benchmark_suite(*, schema_name: str = 'bench_phase6', keep_tenant: bool = False) -> dict:
    with schema_context('public'):
        Client.objects.filter(schema_name=schema_name).delete()
        tenant = Client(schema_name=schema_name, name='Phase 6 Load Benchmark')
        tenant.auto_create_schema = True
        tenant.save()
        Domain.objects.create(domain=f'{schema_name}.localhost', tenant=tenant, is_primary=True)

    try:
        with schema_context(schema_name):
            organizer = User.objects.create_user(
                username='bench_org',
                password='pw',
                role='organizer',
            )
            venue = Venue.objects.create(name='Bench Grand Hall', city='Tripoli', capacity=1000)
            TenantMessagingSettings.objects.create(
                provider='placeholder',
                daily_recipient_cap=2000,
                messaging_tier='TIER_10K',
            )

            # 1. 500-guest WhatsApp campaign enqueue + Placeholder delivery
            invites_event = Event.objects.create(
                organizer=organizer,
                title='Bench 500 Invites Event',
                date=timezone.now() + timedelta(days=5),
                venue=venue,
                access_mode=AccessMode.PERSONAL_INVITES,
                status=EventStatus.UPCOMING,
                invitation_config={'template_id': 'royal_navy'},
            )
            guests = [
                EventGuest(
                    event=invites_event,
                    snapshot_name=f'Bench Guest {i}',
                    snapshot_phone=f'+21891555{i:04d}',
                    qr_token=uuid.uuid4(),
                    rsvp_token=uuid.uuid4(),
                )
                for i in range(500)
            ]
            EventGuest.objects.bulk_create(guests)

            with override_settings(WHATSAPP_ENFORCE_QUIET_HOURS=False):
                t0 = time.perf_counter()
                with patch('invitations.messaging_service._schedule_outbox_delivery'):
                    camp_res = create_or_launch_campaign(
                        event=invites_event,
                        user=organizer,
                        action_mode='send_now',
                        filter_mode='unsent',
                        consent_accepted=True,
                        defer_over_cap=False,
                    )
                enqueue_ms = round((time.perf_counter() - t0) * 1000.0, 2)

                outbox_ids = list(
                    InvitationOutbox.objects.filter(
                        event=invites_event,
                        status=InvitationDeliveryStatus.QUEUED,
                    ).values_list('id', flat=True)
                )
                send_latencies: list[float] = []
                t1 = time.perf_counter()
                for oid in outbox_ids:
                    s0 = time.perf_counter()
                    process_outbox_item(str(oid), schema_name)
                    send_latencies.append((time.perf_counter() - s0) * 1000.0)
                delivery_total_ms = round((time.perf_counter() - t1) * 1000.0, 2)

            # 2. 50 concurrent Pillow card preview renders
            renderer = PillowCardRenderer()
            tmpl_id, pal_id, fields, _ = resolve_render_params(invites_event)
            render_ctx = event_to_render_context(invites_event)

            def _render_one(idx: int) -> float:
                r0 = time.perf_counter()
                img = renderer.render_card(
                    tmpl_id,
                    pal_id,
                    fields,
                    render_ctx,
                    qr_payload=f'GFP1:{uuid.uuid4()}',
                    guest_name=f'Guest {idx}',
                    scale=0.5,
                )
                if not img:
                    raise RuntimeError('Empty render output')
                return (time.perf_counter() - r0) * 1000.0

            tr0 = time.perf_counter()
            with ThreadPoolExecutor(max_workers=10) as pool:
                render_latencies = list(pool.map(_render_one, range(50)))
            render_total_ms = round((time.perf_counter() - tr0) * 1000.0, 2)

            # 3. 20 concurrent gate devices syncing Event Pass entries
            pass_event = Event.objects.create(
                organizer=organizer,
                title='Bench Concurrent Gate',
                date=timezone.now(),
                venue=venue,
                access_mode=AccessMode.EVENT_PASS,
                status=EventStatus.LIVE,
            )
            ev_pass = EventPass.objects.create(event=pass_event, label='Bench Host', quota=200)
            pass_payload = ev_pass.qr_payload
            org_id = organizer.id

        # Run gate scan threads OUTSIDE any single outer transaction so Postgres commits cleanly
        def _gate_scan(device_idx: int) -> tuple[bool, float]:
            close_old_connections()
            g0 = time.perf_counter()
            try:
                with schema_context(schema_name):
                    with transaction.atomic():
                        u = User.objects.get(id=org_id)
                        outcome = record_pass_entry(
                            raw_token=pass_payload,
                            user=u,
                            owning_organizer_id=org_id,
                            party_size=2,
                            idempotency_key=str(uuid.uuid4()),
                            gate_name=f'Gate-{device_idx}',
                            device_info=f'scanner-{device_idx}',
                        )
                        return outcome.ok, (time.perf_counter() - g0) * 1000.0
            finally:
                close_old_connections()

        tg0 = time.perf_counter()
        with ThreadPoolExecutor(max_workers=10) as pool:
            gate_results = list(pool.map(_gate_scan, range(20)))
        gate_total_ms = round((time.perf_counter() - tg0) * 1000.0, 2)

        with schema_context(schema_name):
            ev_pass.refresh_from_db()
            final_entered = ev_pass.entered_count

        gate_latencies = [lat for ok, lat in gate_results if ok]
        gate_ok_count = sum(1 for ok, _ in gate_results if ok)

        return {
            'campaign_500': {
                'queued_count': camp_res.get('queued_count', 0),
                'processed_count': len(outbox_ids),
                'enqueue_ms': enqueue_ms,
                'enqueue_avg_ms': round(enqueue_ms / 500.0, 3),
                'delivery_total_ms': delivery_total_ms,
                'delivery_avg_ms': round(sum(send_latencies) / max(1, len(send_latencies)), 2),
                'delivery_p95_ms': _percentile(send_latencies, 95),
                'throughput_msgs_per_sec': round(len(outbox_ids) / max(0.001, delivery_total_ms / 1000.0), 1),
            },
            'preview_50_concurrent': {
                'count': len(render_latencies),
                'total_ms': render_total_ms,
                'avg_ms': round(sum(render_latencies) / max(1, len(render_latencies)), 2),
                'p95_ms': _percentile(render_latencies, 95),
                'throughput_renders_per_sec': round(50 / max(0.001, render_total_ms / 1000.0), 1),
            },
            'gate_20_concurrent': {
                'requests': len(gate_results),
                'succeeded': gate_ok_count,
                'expected_headcount': 40,
                'actual_headcount': final_entered,
                'total_ms': gate_total_ms,
                'avg_ms': round(sum(gate_latencies) / max(1, len(gate_latencies)), 2),
                'p95_ms': _percentile(gate_latencies, 95),
            },
        }
    finally:
        if not keep_tenant:
            with schema_context('public'):
                Client.objects.filter(schema_name=schema_name).delete()


class Command(BaseCommand):
    help = 'Runs Phase 6 load & concurrency benchmarks (500-guest campaign, 50 preview renders, 20 gate scans).'

    def add_arguments(self, parser):
        parser.add_argument('--keep', action='store_true', help='Keep temporary benchmark tenant schema.')

    def handle(self, *args, **options):
        metrics = run_benchmark_suite(keep_tenant=bool(options.get('keep')))
        self.stdout.write(json.dumps(metrics, indent=2))
