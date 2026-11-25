import os
import logging
from typing import List, Dict, Any, Optional
from django.conf import settings

from notifications.types import NotificationTypeSpec
from .base import NotificationProvider, MulticastResult

logger = logging.getLogger('notifications.fcm')

_firebase_app = None


def _get_firebase_app():
    """
    Lazy initialization of Firebase Admin SDK.
    Never executed at import time or during Django settings evaluation.
    """
    global _firebase_app
    if _firebase_app is not None:
        return _firebase_app

    try:
        import firebase_admin
        from firebase_admin import credentials

        cred_path = getattr(settings, 'FIREBASE_CREDENTIALS_PATH', '')
        if not cred_path or not os.path.exists(cred_path):
            # Check relative to backend dir or current working directory
            alt_path = os.path.join(settings.BASE_DIR.parent, 'firebase-service-account.json')
            if os.path.exists(alt_path):
                cred_path = alt_path
            else:
                alt_app_path = os.path.join(settings.BASE_DIR, 'firebase-service-account.json')
                if os.path.exists(alt_app_path):
                    cred_path = alt_app_path

        if not cred_path or not os.path.exists(cred_path):
            logger.warning("[FCM_INIT] Credentials file not found at %s. FCM will not initialize.", cred_path)
            return None

        try:
            _firebase_app = firebase_admin.get_app('guestflow')
            return _firebase_app
        except ValueError:
            pass

        cred = credentials.Certificate(cred_path)
        _firebase_app = firebase_admin.initialize_app(cred, name='guestflow')
        logger.info("[FCM_INIT] Firebase app initialized successfully using %s", cred_path)
        return _firebase_app
    except Exception as exc:
        logger.error("[FCM_INIT_ERROR] Failed to initialize Firebase Admin: %s", exc)
        return None


class FCMNotificationProvider(NotificationProvider):
    """
    Firebase Cloud Messaging HTTP v1 provider.
    Supports multicast delivery, chunks up to 500 tokens, pruned invalid tokens,
    and strict data-privacy compliance (IDs and type only in payload).
    """

    def send_multicast(
        self,
        tokens: List[str],
        spec: NotificationTypeSpec,
        params: Dict[str, Any],
        locale: str = 'ar',
    ) -> MulticastResult:
        if not tokens:
            return MulticastResult()

        is_test = bool(params.get('is_test'))
        title = None
        body = None

        # Display visible banner if not data-only OR if custom title / test dispatch is provided
        if is_test or params.get('custom_title') or not spec.is_data_only:
            title = params.get('custom_title') or params.get('title') or spec.render_title(locale, params=params)
            body = params.get('custom_body') or params.get('body') or spec.render_body(params, locale)

        # Build sanitized push payload: IDs, type, and targeted LiveUpdate refresh scopes
        refresh_scopes = spec.get_refresh_scopes(params)
        data_payload = {
            'type': str(spec.name),
            'priority': str(spec.priority),
            'refresh': ','.join(refresh_scopes),
        }
        if title:
            data_payload['title'] = str(title)
        if body:
            data_payload['body'] = str(body)
        if 'notification_id' in params and params['notification_id']:
            data_payload['notification_id'] = str(params['notification_id'])
        if 'event_id' in params and params['event_id']:
            data_payload['event_id'] = str(params['event_id'])

        # Never collapse test dispatches so consecutive tests arrive reliably
        collapse_key = None if is_test else spec.get_collapse_key(params)

        app = _get_firebase_app()
        has_firebase_admin = False
        if app:
            try:
                from firebase_admin import messaging
                has_firebase_admin = True
            except ImportError:
                has_firebase_admin = False

        if not has_firebase_admin:
            # Fallback directly to FcmHttpV1Provider (Zero-Dependency FCM HTTP v1)
            logger.info("[FCM_V1_FALLBACK] firebase-admin package unavailable; dispatching via FcmHttpV1Provider.")
            try:
                from .fcm_http_v1 import FcmHttpV1Provider
                from .push_base import PushMessage

                v1_prov = FcmHttpV1Provider()
                overall_result = MulticastResult()
                for token in tokens:
                    push_msg = PushMessage(
                        device_token=token,
                        title=title,
                        body=body,
                        data=data_payload,
                        priority='high' if spec.priority == 'critical' else 'normal',
                        collapse_key=collapse_key,
                    )
                    res = v1_prov.send(push_msg)
                    if res.success:
                        overall_result.success_count += 1
                    else:
                        overall_result.failure_count += 1
                        if res.should_deactivate_token:
                            overall_result.unregistered_tokens.append(token)
                        elif res.is_transient:
                            overall_result.transient_error_tokens.append(token)
                return overall_result
            except Exception as exc:
                logger.error("[FCM_V1_FALLBACK_FAILED] Error dispatching via FcmHttpV1Provider: %s", exc)
                return MulticastResult(failure_count=len(tokens), transient_error_tokens=tokens)

        notification_content = None
        android_notification = None

        if title:
            notification_content = messaging.Notification(
                title=title,
                body=body,
            )
            android_notification = messaging.AndroidNotification(
                channel_id='guestflow_high_importance',
                default_sound=True,
                default_vibrate_timings=True,
                priority='max',
                visibility='public',
            )

        # Android & APNs configurations
        android_config = messaging.AndroidConfig(
            priority='high',
            collapse_key=collapse_key,
            notification=android_notification,
        )
        apns_config = messaging.APNSConfig(
            headers={'apns-collapse-id': collapse_key} if collapse_key else None,
            payload=messaging.APNSPayload(
                aps=messaging.Aps(
                    alert=messaging.ApsAlert(title=title, body=body) if title else None,
                    content_available=True,
                    sound='default' if title else None,
                ),
            ),
        )

        batch_size = getattr(settings, 'FCM_BATCH_SIZE', 500)
        overall_result = MulticastResult()

        for i in range(0, len(tokens), batch_size):
            token_chunk = tokens[i:i + batch_size]
            message = messaging.MulticastMessage(
                tokens=token_chunk,
                data=data_payload,
                notification=notification_content,
                android=android_config,
                apns=apns_config,
            )

            try:
                batch_response = messaging.send_each_for_multicast(message, app=app)
                overall_result.success_count += batch_response.success_count
                overall_result.failure_count += batch_response.failure_count

                for idx, resp in enumerate(batch_response.responses):
                    token = token_chunk[idx]
                    token_prefix = f"{token[:12]}...{token[-6:]}" if len(token) > 18 else token
                    if resp.success:
                        logger.info("[FCM_TOKEN_DELIVERY] Token: %s Status: SUCCESS MessageId: %s", token_prefix, resp.message_id)
                    else:
                        err = resp.exception
                        err_code = getattr(err, 'code', '') or str(err)
                        logger.info("[FCM_TOKEN_DELIVERY] Token: %s Status: FAILED Error: %s Code: %s", token_prefix, err, err_code)

                        # Detect unregistered tokens for database purging
                        if isinstance(err, messaging.UnregisteredError) or 'UNREGISTERED' in str(err_code).upper() or 'REGISTRATION_TOKEN_NOT_REGISTERED' in str(err_code).upper():
                            logger.info("[FCM_TOKEN_UNREGISTERED] Token %s marked for deletion: %s", token_prefix, err)
                            overall_result.unregistered_tokens.append(token)
                        else:
                            logger.warning("[FCM_DELIVERY_TRANSIENT] Token %s transient error: %s", token_prefix, err)
                            overall_result.transient_error_tokens.append(token)

            except Exception as e:
                logger.error("[FCM_BATCH_EXCEPTION] Error delivering chunk of %d tokens: %s", len(token_chunk), e)
                overall_result.failure_count += len(token_chunk)
                overall_result.transient_error_tokens.extend(token_chunk)

        logger.info(
            "[FCM_SENT] Type=%s Success=%d Failed=%d Unregistered=%d",
            spec.name,
            overall_result.success_count,
            overall_result.failure_count,
            len(overall_result.unregistered_tokens),
        )
        return overall_result
