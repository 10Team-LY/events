import time
import json
import base64
import urllib.request
import urllib.error
from datetime import timedelta
from django.db import connection, transaction
from django.utils import timezone
from django.conf import settings
from rest_framework import permissions, status
from rest_framework.views import APIView
from rest_framework.response import Response
from django_tenants.utils import schema_context, get_public_schema_name

from accounts.permissions import IsAdmin
from .models import (
    Client,
    UserDirectory,
    SubscriptionPlan,
    PaymentVerification,
    PlatformAuditLog,
    PlatformSettings,
    AccountDeletionRequest,
)


def log_audit_action(request, action, target_type, target_id, details=None):
    """Helper to record immutable audit log entries."""
    try:
        ip = request.META.get('HTTP_X_FORWARDED_FOR') or request.META.get('REMOTE_ADDR')
        if ip and ',' in ip:
            ip = ip.split(',')[0].strip()
        PlatformAuditLog.objects.create(
            admin_username=request.user.username if request.user else 'system',
            action=action,
            target_type=target_type,
            target_id=str(target_id),
            details=details or {},
            ip_address=ip if ip and len(ip) <= 45 else None
        )
    except Exception as e:
        pass


class AdminDashboardOverviewView(APIView):
    """
    GET /api/public/admin/dashboard/overview/
    Platform Super Admin aggregated overview: KPIs, trends, recent activity.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        now = timezone.now()
        date_range = request.query_params.get('range', '30d')
        
        days_map = {'today': 1, '7d': 7, '30d': 30, '90d': 90}
        days = days_map.get(date_range, 30)
        since_date = (now - timedelta(days=days)).date() if date_range != 'all' else None

        tenants_qs = Client.objects.exclude(schema_name='public')
        total_organizers = tenants_qs.count()
        active_organizers = tenants_qs.filter(is_active=True).count()
        suspended_organizers = tenants_qs.filter(is_active=False).count()
        on_trial_organizers = tenants_qs.filter(on_trial=True).count()

        # Cross-tenant event & guest statistics
        total_events = 0
        active_events = 0
        total_guests = 0
        confirmed_rsvps = 0
        total_checkins = 0

        # Iterate active schemas safely
        for tenant in tenants_qs.filter(is_active=True, provisioning_status=Client.ProvisioningStatus.READY)[:50]:
            try:
                with schema_context(tenant.schema_name):
                    from events.models import Event, Guest, CheckInLog
                    ev_qs = Event.objects.all()
                    total_events += ev_qs.count()
                    active_events += ev_qs.filter(status='live').count()

                    g_qs = Guest.objects.all()
                    total_guests += g_qs.count()
                    confirmed_rsvps += g_qs.filter(rsvp_status='confirmed').count()
                    total_checkins += CheckInLog.objects.count()
            except Exception:
                continue

        # Subscriptions & payments
        active_subscriptions = tenants_qs.filter(is_active=True, on_trial=False).count()
        pending_payments = PaymentVerification.objects.filter(status=PaymentVerification.Status.PENDING).count()
        
        # Monthly revenue calculation based on active plans
        monthly_revenue = 0.0
        for tenant in tenants_qs.filter(is_active=True, plan__isnull=False):
            if tenant.plan:
                if tenant.plan.billing_cycle == 'yearly':
                    monthly_revenue += float(tenant.plan.price) / 12.0
                elif tenant.plan.billing_cycle == 'weekly':
                    monthly_revenue += float(tenant.plan.price) * 4.33
                else:
                    monthly_revenue += float(tenant.plan.price)

        # Recent activities
        recent_audits = PlatformAuditLog.objects.all().order_by('-created_at')[:8]
        activity_feed = [
            {
                "id": a.id,
                "admin": a.admin_username,
                "action": a.action,
                "target_type": a.target_type,
                "target_id": a.target_id,
                "timestamp": a.created_at.isoformat(),
                "details": a.details
            }
            for a in recent_audits
        ]

        # Recent organizer signups
        recent_tenants = [
            {
                "id": t.id,
                "slug": str(t.slug),
                "name": t.name or t.schema_name,
                "schema_name": t.schema_name,
                "email": t.contact_email,
                "created_on": t.created_on.isoformat() if t.created_on else None,
                "status": "active" if t.is_active else "inactive",
                "on_trial": t.on_trial,
                "provisioning_status": t.provisioning_status
            }
            for t in tenants_qs.order_by('-created_on')[:5]
        ]

        return Response({
            "kpis": {
                "total_organizers": total_organizers,
                "active_organizers": active_organizers,
                "suspended_organizers": suspended_organizers,
                "on_trial_organizers": on_trial_organizers,
                "total_events": total_events,
                "active_events": active_events,
                "total_guests": total_guests,
                "confirmed_rsvps": confirmed_rsvps,
                "total_checkins": total_checkins,
                "active_subscriptions": active_subscriptions,
                "pending_payments": pending_payments,
                "monthly_revenue": round(monthly_revenue, 2),
            },
            "activity_feed": activity_feed,
            "recent_organizers": recent_tenants,
            "date_range": date_range,
        }, status=status.HTTP_200_OK)


class AdminRabbitMQMonitoringView(APIView):
    """
    GET /api/public/admin/monitoring/rabbitmq/
    Secure backend proxy to RabbitMQ Management API (no credentials exposed).
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        user = getattr(settings, 'RABBITMQ_USER', 'guestflow')
        password = getattr(settings, 'RABBITMQ_PASSWORD', 'change-me')
        base_url = "http://rabbitmq:15672/api"

        auth_header = "Basic " + base64.b64encode(f"{user}:{password}".encode()).decode()

        def fetch_api(endpoint):
            req = urllib.request.Request(f"{base_url}/{endpoint}")
            req.add_header("Authorization", auth_header)
            with urllib.request.urlopen(req, timeout=2.0) as res:
                return json.loads(res.read().decode())

        try:
            overview = fetch_api("overview")
            queues_raw = fetch_api("queues")

            queues = []
            for q in queues_raw:
                queues.append({
                    "name": q.get("name"),
                    "vhost": q.get("vhost"),
                    "state": q.get("state"),
                    "messages": q.get("messages", 0),
                    "messages_ready": q.get("messages_ready", 0),
                    "messages_unacknowledged": q.get("messages_unacknowledged", 0),
                    "consumers": q.get("consumers", 0),
                    "publish_rate": q.get("message_stats", {}).get("publish_details", {}).get("rate", 0.0),
                    "deliver_rate": q.get("message_stats", {}).get("deliver_get_details", {}).get("rate", 0.0),
                    "memory_bytes": q.get("memory", 0)
                })

            return Response({
                "status": "online",
                "version": overview.get("rabbitmq_version"),
                "cluster_name": overview.get("cluster_name"),
                "node": overview.get("node"),
                "object_totals": overview.get("object_totals", {}),
                "queue_totals": overview.get("queue_totals", {}),
                "message_stats": {
                    "publish": overview.get("message_stats", {}).get("publish", 0),
                    "deliver": overview.get("message_stats", {}).get("deliver_get", 0),
                    "publish_rate": overview.get("message_stats", {}).get("publish_details", {}).get("rate", 0.0),
                    "deliver_rate": overview.get("message_stats", {}).get("deliver_get_details", {}).get("rate", 0.0),
                },
                "queues": queues
            }, status=status.HTTP_200_OK)

        except Exception as e:
            return Response({
                "status": "offline",
                "error": str(e),
                "broker": "RabbitMQ 3.13 Management Plugin",
                "queues": []
            }, status=status.HTTP_200_OK)


class AdminCeleryMonitoringView(APIView):
    """
    GET /api/public/admin/monitoring/celery/
    Real-time Celery worker & task inspection via Celery inspect API.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        try:
            from core.celery import app as celery_app
            insp = celery_app.control.inspect(timeout=1.2)
            if not insp:
                return Response({"status": "offline", "workers": []}, status=status.HTTP_200_OK)

            ping_data = insp.ping() or {}
            stats_data = insp.stats() or {}
            active_data = insp.active() or {}
            reserved_data = insp.reserved() or {}
            registered_data = insp.registered() or {}

            workers = []
            for worker_name, is_ok in ping_data.items():
                w_stats = stats_data.get(worker_name, {})
                w_active = active_data.get(worker_name, [])
                w_reserved = reserved_data.get(worker_name, [])
                w_tasks = registered_data.get(worker_name, [])

                workers.append({
                    "name": worker_name,
                    "status": "online" if is_ok.get("ok") == "pong" else "unresponsive",
                    "pid": w_stats.get("pid"),
                    "uptime": w_stats.get("uptime", 0),
                    "concurrency": w_stats.get("pool", {}).get("max-concurrency", 0),
                    "active_tasks_count": len(w_active),
                    "reserved_tasks_count": len(w_reserved),
                    "registered_tasks": w_tasks[:15],
                    "active_tasks": [
                        {
                            "id": t.get("id"),
                            "name": t.get("name"),
                            "args": str(t.get("args"))[:60],
                            "time_start": t.get("time_start")
                        }
                        for t in w_active[:5]
                    ]
                })

            return Response({
                "status": "online" if workers else "offline",
                "total_workers": len(workers),
                "workers": workers
            }, status=status.HTTP_200_OK)
        except Exception as e:
            return Response({
                "status": "error",
                "error": str(e),
                "workers": []
            }, status=status.HTTP_200_OK)


class AdminEventsOverviewView(APIView):
    """
    GET /api/public/admin/events/
    Platform-wide administrative events overview cross-tenants.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        search = request.query_params.get('search', '').lower().strip()
        status_filter = request.query_params.get('status', '').strip()

        events_list = []
        tenants = Client.objects.exclude(schema_name='public').filter(is_active=True, provisioning_status='ready')

        for tenant in tenants:
            try:
                with schema_context(tenant.schema_name):
                    from events.models import Event, Guest, CheckInLog
                    qs = Event.objects.all().select_related('venue')
                    if status_filter:
                        qs = qs.filter(status=status_filter)

                    for ev in qs[:20]:
                        if search and search not in ev.title.lower() and search not in (tenant.name or '').lower():
                            continue

                        guests_count = Guest.objects.filter(event=ev).count()
                        confirmed_count = Guest.objects.filter(event=ev, rsvp_status='confirmed').count()
                        checkins_count = CheckInLog.objects.filter(event=ev).count()

                        events_list.append({
                            "id": f"{tenant.schema_name}_{ev.id}",
                            "event_id": ev.id,
                            "title": ev.title,
                            "organizer_name": tenant.name or tenant.schema_name,
                            "tenant_slug": str(tenant.slug),
                            "schema_name": tenant.schema_name,
                            "venue_name": ev.venue.name if ev.venue else (ev.venue_name or '—'),
                            "date": ev.date.isoformat() if ev.date else None,
                            "status": ev.status,
                            "total_guests": guests_count,
                            "confirmed_guests": confirmed_count,
                            "checkins_count": checkins_count,
                        })
            except Exception:
                continue

        # Sort by date desc
        events_list.sort(key=lambda x: x.get('date') or '', reverse=True)

        return Response({
            "count": len(events_list),
            "results": events_list[:50]
        }, status=status.HTTP_200_OK)


class AdminVenuesOverviewView(APIView):
    """
    GET /api/public/admin/venues/
    Platform-wide administrative venues overview cross-tenants.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        venues_list = []
        tenants = Client.objects.exclude(schema_name='public').filter(is_active=True, provisioning_status='ready')

        for tenant in tenants:
            try:
                with schema_context(tenant.schema_name):
                    from events.models import Venue, Event
                    for v in Venue.objects.all()[:15]:
                        events_count = Event.objects.filter(venue=v).count()
                        venues_list.append({
                            "id": f"{tenant.schema_name}_{v.id}",
                            "venue_id": v.id,
                            "name": v.name,
                            "city": v.city or '—',
                            "address": v.address or '—',
                            "capacity": v.capacity,
                            "has_location": bool(v.latitude and v.longitude),
                            "events_count": events_count,
                            "organizer_name": tenant.name or tenant.schema_name,
                            "tenant_slug": str(tenant.slug),
                            "schema_name": tenant.schema_name
                        })
            except Exception:
                continue

        return Response({
            "count": len(venues_list),
            "results": venues_list
        }, status=status.HTTP_200_OK)


class AdminUsersOverviewView(APIView):
    """
    GET /api/public/admin/users/
    Platform-wide user accounts across all schemas.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        search = request.query_params.get('search', '').lower().strip()
        role_filter = request.query_params.get('role', '').strip()

        qs = UserDirectory.objects.all().select_related('tenant').order_by('-created_at')
        if role_filter:
            qs = qs.filter(role=role_filter)

        results = []
        for u in qs[:100]:
            if search and search not in u.username.lower() and search not in (u.email or '').lower():
                continue

            results.append({
                "id": u.id,
                "username": u.username,
                "email": u.email or '—',
                "phone": u.phone_number or '—',
                "role": u.role,
                "tenant_name": u.tenant.name if u.tenant else 'Platform Owner (Public)',
                "tenant_slug": str(u.tenant.slug) if u.tenant else None,
                "schema_name": u.tenant.schema_name if u.tenant else 'public',
                "created_at": u.created_at.isoformat() if u.created_at else None
            })

        return Response({
            "count": len(results),
            "results": results
        }, status=status.HTTP_200_OK)


class AdminSubscriptionsView(APIView):
    """
    GET, PATCH /api/public/admin/subscriptions/
    Subscription plans & tenant active subscription management.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        plans = list(SubscriptionPlan.objects.filter(is_active=True).values())
        tenants = Client.objects.exclude(schema_name='public').select_related('plan').order_by('-created_on')

        subscriptions = []
        for t in tenants:
            subscriptions.append({
                "tenant_id": t.id,
                "slug": str(t.slug),
                "organizer_name": t.name or t.schema_name,
                "schema_name": t.schema_name,
                "contact_email": t.contact_email,
                "is_active": t.is_active,
                "on_trial": t.on_trial,
                "paid_until": t.paid_until.isoformat() if t.paid_until else None,
                "plan_name": t.plan.name if t.plan else ('Trial' if t.on_trial else 'No Plan'),
                "plan_price": float(t.plan.price) if t.plan else 0.0,
                "plan_cycle": t.plan.billing_cycle if t.plan else 'trial',
                "created_on": t.created_on.isoformat() if t.created_on else None
            })

        return Response({
            "plans": plans,
            "subscriptions": subscriptions
        }, status=status.HTTP_200_OK)

    def patch(self, request):
        slug = request.data.get('slug')
        if not slug:
            return Response({"error": "Tenant slug required."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            tenant = Client.objects.get(slug=slug)
        except Client.DoesNotExist:
            return Response({"error": "Tenant not found."}, status=status.HTTP_404_NOT_FOUND)

        is_active = request.data.get('is_active')
        on_trial = request.data.get('on_trial')
        paid_until = request.data.get('paid_until')
        plan_id = request.data.get('plan_id')

        if is_active is not None:
            tenant.is_active = bool(is_active)
        if on_trial is not None:
            tenant.on_trial = bool(on_trial)
        if paid_until:
            tenant.paid_until = paid_until
        if plan_id:
            try:
                tenant.plan = SubscriptionPlan.objects.get(id=plan_id)
            except SubscriptionPlan.DoesNotExist:
                pass

        tenant.save()
        log_audit_action(
            request, 
            action='subscription.update', 
            target_type='tenant', 
            target_id=str(tenant.slug),
            details={"is_active": tenant.is_active, "on_trial": tenant.on_trial, "paid_until": str(tenant.paid_until)}
        )

        return Response({
            "message": "Subscription updated successfully.",
            "is_active": tenant.is_active,
            "on_trial": tenant.on_trial,
            "paid_until": str(tenant.paid_until)
        }, status=status.HTTP_200_OK)


class AdminPaymentsView(APIView):
    """
    GET, POST /api/public/admin/payments/
    Manual bank transfer payment verification & approval.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        status_filter = request.query_params.get('status', '').strip()
        qs = PaymentVerification.objects.all().select_related('tenant', 'plan')
        if status_filter:
            qs = qs.filter(status=status_filter)

        payments = []
        for p in qs[:50]:
            payments.append({
                "id": p.id,
                "tenant_name": p.tenant.name or p.tenant.schema_name,
                "tenant_slug": str(p.tenant.slug),
                "plan_name": p.plan.name if p.plan else 'Custom Plan',
                "amount": float(p.amount),
                "currency": p.currency,
                "payment_method": p.payment_method,
                "reference_number": p.reference_number,
                "receipt_url": p.receipt_url,
                "status": p.status,
                "admin_notes": p.admin_notes,
                "submitted_by": p.submitted_by_name or p.tenant.name,
                "submitted_at": p.created_at.isoformat() if p.created_at else None,
                "reviewed_at": p.reviewed_at.isoformat() if p.reviewed_at else None
            })

        return Response({"results": payments}, status=status.HTTP_200_OK)

    def post(self, request):
        payment_id = request.data.get('payment_id')
        action = request.data.get('action') # 'approve' or 'reject'
        notes = request.data.get('notes', '').strip()

        if not payment_id or action not in ('approve', 'reject'):
            return Response({"error": "payment_id and action (approve/reject) are required."}, status=status.HTTP_400_BAD_REQUEST)

        try:
            payment = PaymentVerification.objects.get(id=payment_id)
        except PaymentVerification.DoesNotExist:
            return Response({"error": "Payment record not found."}, status=status.HTTP_404_NOT_FOUND)

        if action == 'approve':
            payment.status = PaymentVerification.Status.APPROVED
            payment.reviewed_at = timezone.now()
            payment.admin_notes = notes
            payment.save()

            # Activate tenant and extend paid_until
            tenant = payment.tenant
            tenant.is_active = True
            tenant.on_trial = False
            days = 30
            if payment.plan:
                if payment.plan.billing_cycle == 'yearly':
                    days = 365
                elif payment.plan.billing_cycle == 'weekly':
                    days = 7
            tenant.paid_until = (timezone.now() + timedelta(days=days)).date()
            if payment.plan:
                tenant.plan = payment.plan
            tenant.save()

            log_audit_action(request, 'payment.approved', 'payment', payment.id, {"amount": float(payment.amount), "tenant": tenant.schema_name})
            return Response({"message": "Payment approved and subscription activated."}, status=status.HTTP_200_OK)
        else:
            payment.status = PaymentVerification.Status.REJECTED
            payment.reviewed_at = timezone.now()
            payment.admin_notes = notes
            payment.save()
            log_audit_action(request, 'payment.rejected', 'payment', payment.id, {"reason": notes, "tenant": payment.tenant.schema_name})
            return Response({"message": "Payment rejected."}, status=status.HTTP_200_OK)


class AdminWhatsAppMonitoringView(APIView):
    """
    GET /api/public/admin/communication/whatsapp/
    Aggregated WhatsApp invitation delivery telemetry cross-tenants,
    including quality_rating, tier/daily caps, per-tenant breakdown, and error spike alerts.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        from zoneinfo import ZoneInfo

        total_queued = 0
        total_sent = 0
        total_delivered = 0
        total_read = 0
        total_failed = 0
        total_opted_out = 0
        total_used_today = 0
        total_daily_cap = 0
        worst_quality = 'GREEN'
        primary_tier = 'TIER_250'
        per_tenant = []
        today_tripoli = timezone.now().astimezone(ZoneInfo('Africa/Tripoli')).date()
        quality_rank = {'GREEN': 0, 'YELLOW': 1, 'RED': 2}

        tenants = Client.objects.exclude(schema_name='public').filter(is_active=True, provisioning_status='ready')
        for tenant in tenants:
            try:
                with schema_context(tenant.schema_name):
                    from events.models import EventGuest
                    from invitations.models import DailyMessagingUsage, TenantMessagingSettings

                    g_qs = EventGuest.objects.all()
                    t_queued = g_qs.filter(whatsapp_status='queued').count()
                    t_sent = g_qs.filter(whatsapp_status='sent').count()
                    t_delivered = g_qs.filter(whatsapp_status='delivered').count()
                    t_read = g_qs.filter(whatsapp_status='read').count()
                    t_failed = g_qs.filter(whatsapp_status='failed').count()
                    t_opted_out = g_qs.filter(do_not_message=True).count()
                    t_used_today = DailyMessagingUsage.objects.filter(usage_date=today_tripoli).count()
                    t_settings = TenantMessagingSettings.objects.order_by('-updated_at').first()

                    t_cap = int(getattr(t_settings, 'daily_recipient_cap', 250) or 250)
                    t_tier = getattr(t_settings, 'messaging_tier', 'TIER_250') or 'TIER_250'
                    t_quality = getattr(t_settings, 'quality_rating', 'GREEN') or 'GREEN'
                    t_provider = getattr(t_settings, 'provider', '') or 'placeholder'

                    total_queued += t_queued
                    total_sent += t_sent
                    total_delivered += t_delivered
                    total_read += t_read
                    total_failed += t_failed
                    total_opted_out += t_opted_out
                    total_used_today += t_used_today
                    total_daily_cap += t_cap
                    if quality_rank.get(t_quality, 0) > quality_rank.get(worst_quality, 0):
                        worst_quality = t_quality
                    primary_tier = t_tier

                    per_tenant.append({
                        "schema_name": tenant.schema_name,
                        "name": tenant.name,
                        "provider": t_provider,
                        "messaging_tier": t_tier,
                        "daily_cap": t_cap,
                        "used_today": t_used_today,
                        "quality_rating": t_quality,
                        "queued": t_queued,
                        "sent": t_sent,
                        "delivered": t_delivered,
                        "read": t_read,
                        "failed": t_failed,
                        "opted_out": t_opted_out,
                        "last_spike_alert_at": (
                            t_settings.last_spike_alert_at.isoformat()
                            if t_settings and t_settings.last_spike_alert_at
                            else None
                        ),
                    })
            except Exception:
                continue

        total_delivered_or_read = total_delivered + total_read
        total_processed = total_sent + total_delivered_or_read + total_failed
        success_rate = round((total_delivered_or_read / total_processed * 100), 1) if total_processed > 0 else 100.0

        from integrations.factory import get_messaging_provider
        active_provider = get_messaging_provider()

        spike_logs = list(
            PlatformAuditLog.objects.filter(action='whatsapp_error_spike')
            .order_by('-created_at')[:10]
        )
        recent_alerts = [
            {
                "id": log.id,
                "tenant_schema": log.target_id,
                "details": log.details,
                "created_at": log.created_at.isoformat(),
            }
            for log in spike_logs
        ]

        return Response({
            "summary": {
                "queued": total_queued,
                "sent": total_sent,
                "delivered": total_delivered_or_read,
                "read": total_read,
                "failed": total_failed,
                "opted_out": total_opted_out,
                "total_attempted": total_processed,
                "success_rate": success_rate,
            },
            "provider": {
                "name": active_provider.provider_name,
                "is_placeholder": active_provider.is_placeholder,
                "status": "placeholder" if active_provider.is_placeholder else "healthy",
                "avg_latency_ms": 0 if active_provider.is_placeholder else 145,
            },
            "tier_limits": {
                "quality_rating": worst_quality,
                "messaging_tier": primary_tier,
                "used_today": total_used_today,
                "daily_cap": total_daily_cap or 250,
            },
            "per_tenant": per_tenant,
            "recent_alerts": recent_alerts,
        }, status=status.HTTP_200_OK)


class AdminWhatsAppTenantSettingsView(APIView):
    """
    PATCH /api/public/admin/communication/whatsapp/tenants/<schema_name>/
    Updates daily_recipient_cap, messaging_tier, or quality_rating for a tenant.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def patch(self, request, schema_name: str):
        tenant = Client.objects.filter(schema_name=schema_name).exclude(schema_name='public').first()
        if not tenant:
            return Response({"detail": "Tenant not found."}, status=status.HTTP_404_NOT_FOUND)

        data = request.data if isinstance(request.data, dict) else {}
        with schema_context(tenant.schema_name):
            from invitations.models import TenantMessagingSettings

            obj, _ = TenantMessagingSettings.objects.get_or_create(defaults={"provider": "placeholder"})
            if 'daily_recipient_cap' in data:
                try:
                    obj.daily_recipient_cap = max(1, int(data['daily_recipient_cap']))
                except (ValueError, TypeError):
                    return Response({"daily_recipient_cap": ["Invalid integer."]}, status=status.HTTP_400_BAD_REQUEST)
            if 'messaging_tier' in data and str(data['messaging_tier']).strip():
                obj.messaging_tier = str(data['messaging_tier']).strip()[:32]
            if 'quality_rating' in data and str(data['quality_rating']).strip().upper() in ('GREEN', 'YELLOW', 'RED'):
                obj.quality_rating = str(data['quality_rating']).strip().upper()
            obj.save()

            payload = {
                "schema_name": tenant.schema_name,
                "daily_recipient_cap": obj.daily_recipient_cap,
                "messaging_tier": obj.messaging_tier,
                "quality_rating": obj.quality_rating,
            }

        log_audit_action(request, 'whatsapp.limits_updated', 'tenant', tenant.schema_name, payload)
        return Response(payload, status=status.HTTP_200_OK)


class AdminAuditLogsView(APIView):
    """
    GET /api/public/admin/audit-logs/
    Immutable audit log feed of administrative actions.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        action_filter = request.query_params.get('action', '').strip()
        qs = PlatformAuditLog.objects.all().order_by('-created_at')
        if action_filter:
            qs = qs.filter(action__icontains=action_filter)

        results = [
            {
                "id": a.id,
                "admin_username": a.admin_username,
                "action": a.action,
                "target_type": a.target_type,
                "target_id": a.target_id,
                "details": a.details,
                "ip_address": a.ip_address or '—',
                "created_at": a.created_at.isoformat()
            }
            for a in qs[:100]
        ]
        return Response({"count": len(results), "results": results}, status=status.HTTP_200_OK)


class AdminPlatformSettingsView(APIView):
    """
    GET, PATCH /api/public/admin/settings/
    Global platform configuration & maintenance mode toggle.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        settings_obj, _ = PlatformSettings.objects.get_or_create(id=1)
        return Response({
            "maintenance_mode": settings_obj.maintenance_mode,
            "allow_signups": settings_obj.allow_signups,
            "default_trial_days": settings_obj.default_trial_days,
            "announcement_banner": settings_obj.announcement_banner,
            "support_email": settings_obj.support_email,
            "updated_at": settings_obj.updated_at.isoformat()
        }, status=status.HTTP_200_OK)

    def patch(self, request):
        settings_obj, _ = PlatformSettings.objects.get_or_create(id=1)
        for field in ['maintenance_mode', 'allow_signups', 'default_trial_days', 'announcement_banner', 'support_email']:
            if field in request.data:
                setattr(settings_obj, field, request.data[field])
        settings_obj.save()
        log_audit_action(request, 'settings.update', 'platform_settings', '1', request.data)
        return Response({"message": "Settings updated successfully."}, status=status.HTTP_200_OK)


class AdminFCMRecipientsView(APIView):
    """
    GET /api/public/admin/communication/fcm/recipients/
    Platform-wide recipient discovery across all tenant schemas for FCM testing.
    Returns users with their tenant workspace, role, and registered FCM device status.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        search = request.query_params.get('search', '').lower().strip()
        role_filter = request.query_params.get('role', '').strip()
        has_devices_only = request.query_params.get('has_devices', '').lower() in ('1', 'true')

        qs = UserDirectory.objects.all().select_related('tenant').order_by('-created_at')
        if role_filter:
            qs = qs.filter(role=role_filter)

        from notifications.providers import get_notification_provider
        provider = get_notification_provider()

        recipients = []
        for u in qs[:150]:
            if search:
                user_matches = (
                    search in u.username.lower() or
                    (u.email and search in u.email.lower()) or
                    (u.phone_number and search in u.phone_number.lower()) or
                    (u.tenant and u.tenant.name and search in u.tenant.name.lower())
                )
                if not user_matches:
                    continue

            devices_list = []
            if u.tenant and u.tenant.schema_name and u.tenant.schema_name != 'public':
                try:
                    with schema_context(u.tenant.schema_name):
                        from django.contrib.auth import get_user_model
                        from notifications.models import Device
                        User = get_user_model()
                        target_user = User.objects.filter(username=u.username).first()
                        if target_user:
                            for d in Device.objects.filter(user=target_user):
                                devices_list.append({
                                    "id": d.id,
                                    "platform": d.platform,
                                    "locale": d.locale,
                                    "token_preview": f"{d.token[:12]}...{d.token[-8:]}" if len(d.token) > 20 else d.token,
                                    "last_seen_at": d.last_seen_at.isoformat() if d.last_seen_at else None,
                                    "app_version": d.app_version or '—',
                                })
                except Exception:
                    pass

            if has_devices_only and not devices_list:
                continue

            recipients.append({
                "id": u.id,
                "username": u.username,
                "email": u.email or '—',
                "phone": u.phone_number or '—',
                "role": u.role,
                "tenant_name": u.tenant.name if u.tenant else 'Platform Owner (Public)',
                "tenant_slug": str(u.tenant.slug) if u.tenant else None,
                "schema_name": u.tenant.schema_name if u.tenant else 'public',
                "devices_count": len(devices_list),
                "devices": devices_list,
                "created_at": u.created_at.isoformat() if u.created_at else None,
            })

        total_active_devices = sum(r['devices_count'] for r in recipients)

        return Response({
            "count": len(recipients),
            "total_active_devices": total_active_devices,
            "provider_name": provider.__class__.__name__,
            "results": recipients
        }, status=status.HTTP_200_OK)


class AdminFCMSendTestView(APIView):
    """
    POST /api/public/admin/communication/fcm/send/
    Dispatches a test FCM push notification from Super Admin to any recipient
    in their respective tenant schema.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def post(self, request):
        user_directory_id = request.data.get('user_directory_id')
        if not user_directory_id:
            return Response(
                {"error": "user_directory_id is required."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            user_dir = UserDirectory.objects.select_related('tenant').get(id=int(user_directory_id))
        except (UserDirectory.DoesNotExist, ValueError):
            return Response(
                {"error": f"Recipient with directory ID {user_directory_id} does not exist."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if not user_dir.tenant or user_dir.tenant.schema_name == 'public':
            return Response(
                {"error": "Selected user does not belong to a tenant schema."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        notif_type = request.data.get('type', 'staff_assigned')
        from notifications.types import get_notification_spec
        from notifications.providers import get_notification_provider
        from notifications.services import notify

        spec = get_notification_spec(notif_type)
        if not spec:
            return Response(
                {"error": f"Invalid notification type '{notif_type}'."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        event_title = request.data.get('event_title', 'Grand Opening Gala')
        custom_title = request.data.get('title')
        custom_body = request.data.get('body')
        params = {
            'event_id': request.data.get('event_id') or 1,
            'event_title': event_title,
            'confirmed_count': int(request.data.get('confirmed_count', 12)),
            'declined_count': int(request.data.get('declined_count', 2)),
            'reason': request.data.get('reason', 'Administrative test dispatch'),
            'message': custom_body or f'Platform broadcast regarding {event_title}',
            'custom_title': custom_title,
            'custom_body': custom_body,
            'title': custom_title,
            'body': custom_body,
            'is_test': True,
        }

        with schema_context(user_dir.tenant.schema_name):
            from django.contrib.auth import get_user_model
            from notifications.models import Device
            from events.models import Event
            User = get_user_model()
            target_user = User.objects.filter(username=user_dir.username).first()

            if not target_user:
                return Response(
                    {"error": f"User account '{user_dir.username}' not found in schema '{user_dir.tenant.schema_name}'."},
                    status=status.HTTP_404_NOT_FOUND,
                )

            event_obj = None
            if params.get('event_id'):
                try:
                    event_obj = Event.objects.filter(id=int(params['event_id'])).first()
                except Exception:
                    pass

            devices = list(Device.objects.filter(user=target_user))

            # 1. Record in-app notification row and sync ChangeLog
            created_notifs = notify(
                notification_type=notif_type,
                recipients=target_user,
                params=params,
                event=event_obj,
                skip_dedupe=True,
                enqueue_delivery=False,
            )
            notif_id = created_notifs[0].id if created_notifs else None

            # 2. Create transactional outbox records and enqueue Celery task
            from notifications.services import create_push_deliveries_for_notification
            from notifications.tasks import send_push_notification

            primary_delivery = None
            if created_notifs and devices:
                with transaction.atomic():
                    deliveries = create_push_deliveries_for_notification(
                        notification=created_notifs[0],
                        spec=spec,
                        params=params,
                    )
                    if deliveries:
                        primary_delivery = deliveries[0]
                        for d in deliveries:
                            transaction.on_commit(
                                (lambda deliv_id=str(d.id), s_name=user_dir.tenant.schema_name: send_push_notification.delay(
                                    delivery_id=deliv_id,
                                    schema_name=s_name,
                                ))
                            )

        log_audit_action(
            request,
            action='fcm.test_send_async',
            target_type='user',
            target_id=str(user_dir.id),
            details={
                'username': user_dir.username,
                'tenant': user_dir.tenant.schema_name,
                'type': notif_type,
                'devices_count': len(devices),
                'delivery_id': str(primary_delivery.id) if primary_delivery else None,
            }
        )

        return Response({
            'success': True,
            'status': primary_delivery.status if primary_delivery else ('no_devices' if not devices else 'queued'),
            'delivery_id': str(primary_delivery.id) if primary_delivery else None,
            'message': (
                f"Notification '{notif_type}' successfully enqueued for {user_dir.username} via RabbitMQ + Celery."
                if devices else
                f"User {user_dir.username} currently has 0 registered devices. Saved to in-app inbox (ID #{notif_id})."
            ),
            'target_user': {
                'id': user_dir.id,
                'username': user_dir.username,
                'role': user_dir.role,
                'tenant_name': user_dir.tenant.name or user_dir.tenant.schema_name,
                'tenant_slug': str(user_dir.tenant.slug),
                'schema_name': user_dir.tenant.schema_name,
            },
            'registered_devices_count': len(devices),
            'inbox_notification_id': notif_id,
            'type': notif_type,
            'enqueued_at': timezone.now().isoformat(),
        }, status=status.HTTP_202_ACCEPTED)


class AdminFCMDeliveryStatusView(APIView):
    """
    GET /api/public/admin/communication/fcm/deliveries/<uuid:delivery_id>/
    Polls the real-time lifecycle status of an asynchronous push notification delivery.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request, delivery_id):
        from notifications.models import NotificationDelivery
        from tenants.models import Client

        schema_name = request.query_params.get('schema_name')
        delivery = None

        if schema_name:
            try:
                with schema_context(schema_name):
                    delivery = NotificationDelivery.objects.select_related('recipient').filter(id=delivery_id).first()
            except Exception:
                pass
        else:
            # Query active tenant schemas until delivery is found
            tenants = Client.objects.exclude(schema_name='public').filter(is_active=True)
            for t in tenants:
                try:
                    with schema_context(t.schema_name):
                        found = NotificationDelivery.objects.select_related('recipient').filter(id=delivery_id).first()
                        if found:
                            delivery = found
                            schema_name = t.schema_name
                            break
                except Exception:
                    continue

        if not delivery:
            return Response(
                {"error": f"Delivery with ID '{delivery_id}' not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        token_preview = f"{delivery.device_token[:12]}...{delivery.device_token[-6:]}" if len(delivery.device_token) > 20 else delivery.device_token

        return Response({
            "id": str(delivery.id),
            "status": delivery.status,
            "attempts": delivery.attempts,
            "next_retry_at": delivery.next_retry_at.isoformat() if delivery.next_retry_at else None,
            "last_error_code": delivery.last_error_code or None,
            "last_error_message": delivery.last_error_message or None,
            "provider_message_id": delivery.provider_message_id or None,
            "created_at": delivery.created_at.isoformat(),
            "sent_at": delivery.sent_at.isoformat() if delivery.sent_at else None,
            "expires_at": delivery.expires_at.isoformat(),
            "device_token_preview": token_preview,
            "recipient_username": delivery.recipient.username if delivery.recipient else None,
            "schema_name": delivery.schema_name,
            "notification_type": delivery.notification_type,
            "title": delivery.title,
            "body": delivery.body,
        }, status=status.HTTP_200_OK)


class AdminFCMDeliveriesListView(APIView):
    """
    GET /api/public/admin/communication/fcm/deliveries/
    Lists recent push notification outbox deliveries across tenant workspaces.
    Supports filtering by status, schema_name, and search.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def get(self, request):
        from notifications.models import NotificationDelivery
        from tenants.models import Client

        status_filter = request.query_params.get('status', '').strip().lower()
        schema_filter = request.query_params.get('schema_name', '').strip()
        search = request.query_params.get('search', '').strip().lower()
        limit = min(int(request.query_params.get('limit', 50)), 100)

        tenants = Client.objects.exclude(schema_name='public').filter(is_active=True)
        if schema_filter:
            tenants = tenants.filter(schema_name=schema_filter)

        all_deliveries = []
        for t in tenants:
            try:
                with schema_context(t.schema_name):
                    qs = NotificationDelivery.objects.select_related('recipient').all()
                    if status_filter:
                        qs = qs.filter(status=status_filter)
                    if search:
                        qs = qs.filter(
                            models.Q(recipient__username__icontains=search) |
                            models.Q(title__icontains=search) |
                            models.Q(notification_type__icontains=search) |
                            models.Q(device_token__icontains=search)
                        )

                    for d in qs[:limit]:
                        all_deliveries.append({
                            "id": str(d.id),
                            "tenant_slug": d.tenant_slug,
                            "schema_name": t.schema_name,
                            "tenant_name": t.name or t.schema_name,
                            "recipient_username": d.recipient.username if d.recipient else '—',
                            "device_token_preview": f"{d.device_token[:10]}...{d.device_token[-6:]}" if len(d.device_token) > 18 else d.device_token,
                            "notification_type": d.notification_type,
                            "title": d.title,
                            "status": d.status,
                            "attempts": d.attempts,
                            "last_error_code": d.last_error_code or '—',
                            "last_error_message": d.last_error_message or '—',
                            "provider_message_id": d.provider_message_id or '—',
                            "created_at": d.created_at.isoformat(),
                            "sent_at": d.sent_at.isoformat() if d.sent_at else None,
                            "next_retry_at": d.next_retry_at.isoformat() if d.next_retry_at else None,
                        })
            except Exception:
                continue

        # Sort descending by created_at
        all_deliveries.sort(key=lambda x: x['created_at'], reverse=True)
        all_deliveries = all_deliveries[:limit]

        return Response({
            "count": len(all_deliveries),
            "deliveries": all_deliveries,
        }, status=status.HTTP_200_OK)


class AdminFCMDeliveryRetryView(APIView):
    """
    POST /api/public/admin/communication/fcm/deliveries/<uuid:delivery_id>/retry/
    Manually resets a failed or stuck delivery to QUEUED and re-enqueues the Celery task.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def post(self, request, delivery_id):
        from notifications.models import NotificationDelivery, DeliveryStatus
        from notifications.tasks import send_push_notification
        from tenants.models import Client

        schema_name = request.query_params.get('schema_name')
        delivery = None
        target_schema = None

        if schema_name:
            try:
                with schema_context(schema_name):
                    delivery = NotificationDelivery.objects.filter(id=delivery_id).first()
                    target_schema = schema_name
            except Exception:
                pass
        else:
            tenants = Client.objects.exclude(schema_name='public').filter(is_active=True)
            for t in tenants:
                try:
                    with schema_context(t.schema_name):
                        found = NotificationDelivery.objects.filter(id=delivery_id).first()
                        if found:
                            delivery = found
                            target_schema = t.schema_name
                            break
                except Exception:
                    continue

        if not delivery:
            return Response(
                {"error": f"Delivery with ID '{delivery_id}' not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        with schema_context(target_schema):
            with transaction.atomic():
                delivery = NotificationDelivery.objects.select_for_update().filter(id=delivery_id).first()
                delivery.status = DeliveryStatus.QUEUED
                delivery.attempts = 0
                delivery.next_retry_at = timezone.now()
                delivery.last_error_code = ''
                delivery.last_error_message = ''
                delivery.save(update_fields=['status', 'attempts', 'next_retry_at', 'last_error_code', 'last_error_message', 'updated_at'])

                transaction.on_commit(
                    lambda: send_push_notification.delay(str(delivery.id), target_schema)
                )

        log_audit_action(
            request,
            action='fcm.delivery_manual_retry',
            target_type='notification_delivery',
            target_id=str(delivery.id),
            details={'schema_name': target_schema}
        )

        return Response({
            "success": True,
            "message": f"Delivery '{delivery.id}' re-enqueued for delivery.",
            "status": "queued",
            "id": str(delivery.id),
        }, status=status.HTTP_200_OK)


class AdminCancelTenantDeletionView(APIView):
    """
    POST /api/public/admin/tenants/<slug>/cancel-deletion/
    Cancels a pending or failed organizer account deletion request and restores workspace status.
    """
    permission_classes = [permissions.IsAuthenticated, IsAdmin]

    def post(self, request, slug):
        with schema_context(get_public_schema_name()):
            with transaction.atomic():
                client = Client.objects.select_for_update().filter(slug=slug).first()
                if not client:
                    return Response(
                        {'detail': 'Tenant not found.'},
                        status=status.HTTP_404_NOT_FOUND,
                    )

                reqs = list(
                    AccountDeletionRequest.objects.select_for_update()
                    .filter(
                        tenant=client,
                        status__in=[
                            AccountDeletionRequest.Status.PENDING,
                            AccountDeletionRequest.Status.FAILED,
                        ],
                    )
                    .order_by('requested_at')
                )

                if not reqs and client.deletion_requested_at is None:
                    return Response(
                        {'detail': 'No pending or failed deletion request found for this tenant.'},
                        status=status.HTTP_400_BAD_REQUEST,
                    )

                restore_active = reqs[-1].previous_is_active if reqs else True
                client.is_active = restore_active
                client.deletion_requested_at = None
                client.deletion_scheduled_for = None
                client.save(
                    update_fields=[
                        'is_active',
                        'deletion_requested_at',
                        'deletion_scheduled_for',
                    ]
                )
                for req in reqs:
                    req.status = AccountDeletionRequest.Status.CANCELLED
                    req.save(update_fields=['status'])

                log_audit_action(
                    request,
                    action='tenant.deletion_cancelled',
                    target_type='tenant',
                    target_id=str(client.slug),
                    details={
                        'schema_name': client.schema_name,
                        'cancelled_count': len(reqs),
                    },
                )

        return Response(
            {
                'success': True,
                'detail': 'Tenant deletion request cancelled.',
                'is_active': restore_active,
            },
            status=status.HTTP_200_OK,
        )



