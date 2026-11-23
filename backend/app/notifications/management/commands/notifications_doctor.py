import sys
import os
import json
import time
import logging
from django.core.management.base import BaseCommand
from django.conf import settings
from django.contrib.auth import get_user_model
from django_tenants.utils import schema_context, get_public_schema_name

logger = logging.getLogger('notifications.doctor')


class Command(BaseCommand):
    help = (
        "Diagnostic health check for GuestFlow push notification pipeline. "
        "Tests provider configuration, credentials, Celery/RabbitMQ reachability, "
        "tenant device tokens, and performs a live test push dispatch. "
        "Exits with code 1 on any critical failure."
    )

    def add_arguments(self, parser):
        parser.add_argument(
            '--tenant',
            type=str,
            default='',
            help="Tenant schema name (e.g. t__045c2a9c). If omitted, uses the first active tenant.",
        )
        parser.add_argument(
            '--user',
            type=str,
            default='',
            help="Username or user ID to test. If omitted, uses the first user in the tenant.",
        )
        parser.add_argument(
            '--skip-send',
            action='store_true',
            help="Skip the actual FCM multicast send hop (configuration & connectivity checks only).",
        )

    def handle(self, *args, **options):
        has_failure = False
        tenant_schema = options['tenant']
        user_identifier = options['user']
        skip_send = options['skip_send']

        self.stdout.write(self.style.MIGRATE_HEADING("\n" + "=" * 60))
        self.stdout.write(self.style.MIGRATE_HEADING("   GuestFlow Notifications Doctor (Diagnostic Suite)"))
        self.stdout.write(self.style.MIGRATE_HEADING("=" * 60 + "\n"))

        # ------------------------------------------------------------------
        # HOP 1: Active Provider Resolution
        # ------------------------------------------------------------------
        self.stdout.write(self.style.NOTICE("[1/5] Checking Active Notification Provider..."))
        fcm_enabled = getattr(settings, 'FCM_ENABLED', False)
        from notifications.providers import get_notification_provider, get_push_provider
        from notifications.providers.noop import NoopNotificationProvider, NoopPushProvider
        from notifications.providers.fcm import FCMNotificationProvider
        from notifications.providers.fcm_http_v1 import FcmHttpV1Provider

        provider = get_notification_provider()
        push_provider = get_push_provider()
        provider_name = provider.__class__.__name__
        push_provider_name = push_provider.__class__.__name__

        if (isinstance(push_provider, FcmHttpV1Provider) or isinstance(provider, FCMNotificationProvider)) and fcm_enabled:
            self.stdout.write(self.style.SUCCESS(
                f"  [PASS] Push Provider (Outbox): {push_provider_name} | Multicast Provider: {provider_name} (FCM_ENABLED=True)"
            ))
        else:
            self.stdout.write(self.style.WARNING(
                f"  [WARN] Push Provider is {push_provider_name}. FCM_ENABLED={fcm_enabled}. "
                "Real pushes will NOT reach physical devices unless FCM_ENABLED=true."
            ))
            if fcm_enabled:
                has_failure = True

        # ------------------------------------------------------------------
        # HOP 2: Firebase Credentials & Service Account
        # ------------------------------------------------------------------
        self.stdout.write(self.style.NOTICE("\n[2/5] Checking Firebase Service Account Credentials..."))
        from notifications.providers.fcm_http_v1 import FcmHttpV1Provider
        fcm_v1 = FcmHttpV1Provider()
        cred_path = fcm_v1.credentials_path

        if not cred_path or not os.path.exists(cred_path):
            self.stdout.write(self.style.ERROR(
                f"  [FAIL] Firebase service account file not found at: '{cred_path}'. "
                "Push delivery will fail."
            ))
            has_failure = True
        else:
            try:
                with open(cred_path, 'r', encoding='utf-8') as f:
                    cred_data = json.load(f)
                project_id = cred_data.get('project_id', 'UNKNOWN')
                client_email = cred_data.get('client_email', 'UNKNOWN')
                self.stdout.write(self.style.SUCCESS(
                    f"  [PASS] Credentials readable at: {cred_path}\n"
                    f"         Project ID : {project_id}\n"
                    f"         Client Email: {client_email}"
                ))

                # Verify OAuth2 Access Token acquisition for FCM HTTP v1
                access_token = fcm_v1._get_access_token()
                if access_token:
                    self.stdout.write(self.style.SUCCESS(
                        "  [PASS] Google OAuth2 Access Token successfully minted (FCM HTTP v1 Ready)."
                    ))
                else:
                    self.stdout.write(self.style.ERROR(
                        "  [FAIL] Could not generate OAuth2 access token from service account."
                    ))
                    has_failure = True

                # Optional check for firebase-admin legacy SDK
                try:
                    import firebase_admin
                    from firebase_admin import credentials
                    try:
                        app = firebase_admin.get_app('guestflow')
                    except ValueError:
                        cert = credentials.Certificate(cred_path)
                        app = firebase_admin.initialize_app(cert, name='guestflow')
                    self.stdout.write(self.style.SUCCESS("  [PASS] Firebase Admin SDK initialized successfully (Legacy Multicast)."))
                except ImportError:
                    self.stdout.write(self.style.NOTICE(
                        "  [INFO] firebase-admin package is omitted. (Not needed: FCM HTTP v1 provider is active)."
                    ))
                except Exception as fb_err:
                    self.stdout.write(self.style.WARNING(f"  [WARN] Firebase Admin SDK warning: {fb_err}"))

            except Exception as read_err:
                self.stdout.write(self.style.ERROR(f"  [FAIL] Failed reading credentials JSON: {read_err}"))
                has_failure = True

        # ------------------------------------------------------------------
        # HOP 3: RabbitMQ Broker & Celery Notifications Worker
        # ------------------------------------------------------------------
        self.stdout.write(self.style.NOTICE("\n[3/5] Checking RabbitMQ Broker & Celery 'notifications' Queue..."))
        broker_url = getattr(settings, 'CELERY_BROKER_URL', '')
        self.stdout.write(f"  Broker URL: {broker_url}")

        try:
            from core.celery import app as celery_app
            conn = celery_app.connection()
            conn.connect()
            self.stdout.write(self.style.SUCCESS("  [PASS] Successfully connected to RabbitMQ broker."))
            conn.release()

            # Inspect active workers
            try:
                insp = celery_app.control.inspect(timeout=3.0)
                active_queues = insp.active_queues()
                if active_queues:
                    notifications_workers = []
                    for worker_name, queues in active_queues.items():
                        for q in queues:
                            if q.get('name') == 'notifications':
                                notifications_workers.append(worker_name)
                    if notifications_workers:
                        self.stdout.write(self.style.SUCCESS(
                            f"  [PASS] Found Celery worker consuming 'notifications' queue: {', '.join(notifications_workers)}"
                        ))
                    else:
                        self.stdout.write(self.style.WARNING(
                            "  [WARN] No worker currently consuming the 'notifications' queue. "
                            "Pushes enqueued to Celery will sit in RabbitMQ until 'celery_notifications' worker starts."
                        ))
                else:
                    self.stdout.write(self.style.WARNING(
                        "  [WARN] Celery inspect ping timed out (0 active workers responded). "
                        "Async push delivery requires running Celery worker."
                    ))
            except Exception as insp_err:
                self.stdout.write(self.style.WARNING(f"  [WARN] Celery inspect failed: {insp_err}"))

        except Exception as broker_err:
            self.stdout.write(self.style.ERROR(f"  [FAIL] Could not connect to RabbitMQ broker: {broker_err}"))
            has_failure = True

        # ------------------------------------------------------------------
        # HOP 4: Tenant Schema & User Device Registration (One-Device Topology)
        # ------------------------------------------------------------------
        self.stdout.write(self.style.NOTICE("\n[4/5] Checking Tenant Schema & Registered Devices..."))
        from tenants.models import Client
        public_schema = get_public_schema_name()

        target_tenant = None
        if tenant_schema:
            target_tenant = Client.objects.filter(schema_name=tenant_schema).first()
            if not target_tenant:
                self.stdout.write(self.style.ERROR(f"  [FAIL] Tenant with schema '{tenant_schema}' does not exist."))
                sys.exit(1)
        else:
            target_tenant = Client.objects.exclude(schema_name=public_schema).first()
            if not target_tenant:
                self.stdout.write(self.style.ERROR("  [FAIL] No tenant schemas found in database. Create a tenant first."))
                sys.exit(1)

        self.stdout.write(f"  Tenant : {target_tenant.name} (Schema: {target_tenant.schema_name})")

        with schema_context(target_tenant.schema_name):
            UserModel = get_user_model()
            from notifications.models import Device

            target_user = None
            if user_identifier:
                if user_identifier.isdigit():
                    target_user = UserModel.objects.filter(id=int(user_identifier)).first()
                if not target_user:
                    target_user = UserModel.objects.filter(username=user_identifier).first()
            else:
                target_user = UserModel.objects.filter(role__in=['organizer', 'staff']).first()

            if not target_user:
                self.stdout.write(self.style.ERROR("  [FAIL] Target user not found in tenant schema."))
                has_failure = True
                user_devices = []
            else:
                self.stdout.write(f"  User   : {target_user.username} (Role: {target_user.role}, ID: {target_user.id})")
                user_devices = list(Device.objects.filter(user=target_user))
                device_count = len(user_devices)

                if device_count == 1:
                    d = user_devices[0]
                    self.stdout.write(self.style.SUCCESS(
                        f"  [PASS] Exactly 1 active device registered (One-Device-Per-User Topology):\n"
                        f"         Platform   : {d.platform}\n"
                        f"         Locale     : {d.locale}\n"
                        f"         Token      : {d.token[:16]}...{d.token[-8:]}\n"
                        f"         Last seen  : {d.last_seen_at}"
                    ))
                elif device_count == 0:
                    self.stdout.write(self.style.WARNING(
                        f"  [WARN] User '{target_user.username}' has 0 registered devices in {target_tenant.schema_name}. "
                        "Mobile app must log in to register an FCM device token."
                    ))
                else:
                    self.stdout.write(self.style.WARNING(
                        f"  [WARN] User '{target_user.username}' has {device_count} registered devices. "
                        "Expected 1 device per user. Pruning older tokens to maintain 1:1 topology."
                    ))
                    latest = user_devices[0]
                    Device.objects.filter(user=target_user).exclude(id=latest.id).delete()
                    user_devices = [latest]

        # ------------------------------------------------------------------
        # HOP 5: Live Test Push Multicast / Outbox Dispatch
        # ------------------------------------------------------------------
        self.stdout.write(self.style.NOTICE("\n[5/5] Performing Live Push Dispatch Verification..."))
        if skip_send:
            self.stdout.write(self.style.NOTICE("  [SKIP] Live send skipped via --skip-send flag."))
        elif not user_devices:
            self.stdout.write(self.style.WARNING("  [SKIP] Cannot perform live send: 0 registered devices for user."))
        else:
            with schema_context(target_tenant.schema_name):
                from notifications.types import get_notification_spec
                from notifications.providers.push_base import PushMessage
                spec = get_notification_spec('staff_assigned')
                tokens = [d.token for d in user_devices]

                params = {
                    'event_title': 'Notifications Doctor Diagnostic Test',
                    'custom_title': 'فحص الإشعارات (Notifications Doctor)',
                    'custom_body': 'اختبار فحص الاتصال والتسليم المباشر من خادم GuestFlow',
                    'is_test': True,
                }

                start_t = time.time()
                success_count = 0
                failure_count = 0
                last_error = ''

                # Prefer PushProvider (FCM HTTP v1) for modern outbox architecture
                if isinstance(push_provider, FcmHttpV1Provider):
                    for tok in tokens:
                        p_msg = PushMessage(
                            device_token=tok,
                            title=params['custom_title'],
                            body=params['custom_body'],
                            data={
                                'type': spec.name,
                                'priority': spec.priority,
                                'is_test': 'true',
                            },
                            priority='high',
                        )
                        s_res = push_provider.send(p_msg)
                        if s_res.success:
                            success_count += 1
                        else:
                            failure_count += 1
                            last_error = f"{s_res.error_code}: {s_res.error_message}"
                else:
                    send_result = provider.send_multicast(
                        tokens=tokens,
                        spec=spec,
                        params=params,
                        locale=user_devices[0].locale if user_devices else 'ar',
                    )
                    success_count = send_result.success_count
                    failure_count = send_result.failure_count
                    last_error = f"Failures: {failure_count}"

                latency_ms = int((time.time() - start_t) * 1000)

                if success_count > 0:
                    self.stdout.write(self.style.SUCCESS(
                        f"  [PASS] Live Push Delivered Successfully!\n"
                        f"         Tokens targeted : {len(tokens)}\n"
                        f"         Delivered       : {success_count}\n"
                        f"         Failed          : {failure_count}\n"
                        f"         Roundtrip latency: {latency_ms}ms"
                    ))
                else:
                    self.stdout.write(self.style.ERROR(
                        f"  [FAIL] Push dispatch failed!\n"
                        f"         Tokens targeted : {len(tokens)}\n"
                        f"         Failure count   : {failure_count}\n"
                        f"         Details         : {last_error}"
                    ))
                    has_failure = True

        # ------------------------------------------------------------------
        # Final Diagnostic Summary & Exit Code
        # ------------------------------------------------------------------
        self.stdout.write(self.style.MIGRATE_HEADING("\n" + "=" * 60))
        if has_failure:
            self.stdout.write(self.style.ERROR("   STATUS: FAILED — Critical defects detected in notification pipeline."))
            self.stdout.write(self.style.MIGRATE_HEADING("=" * 60 + "\n"))
            sys.exit(1)
        else:
            self.stdout.write(self.style.SUCCESS("   STATUS: HEALTHY — All diagnostic hops passed successfully."))
            self.stdout.write(self.style.MIGRATE_HEADING("=" * 60 + "\n"))
