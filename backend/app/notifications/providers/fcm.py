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

        app = _get_firebase_app()
        if not app:
            logger.error("[FCM_SEND_ABORTED] Firebase app not initialized. Delivery skipped.")
            return MulticastResult(failure_count=len(tokens), transient_error_tokens=tokens)

        try:
            from firebase_admin import messaging
        except ImportError:
            logger.error("[FCM_IMPORT_ERROR] firebase-admin package is not installed.")
            return MulticastResult(failure_count=len(tokens), transient_error_tokens=tokens)

        # Build sanitized push payload: IDs and type ONLY. Never include names, phones or PII.
        data_payload = {
            'type': str(spec.name),
            'priority': str(spec.priority),
        }
        if 'notification_id' in params:
            data_payload['notification_id'] = str(params['notification_id'])
        if 'event_id' in params and params['event_id']:
            data_payload['event_id'] = str(params['event_id'])

        collapse_key = spec.get_collapse_key(params)

        # Android & APNs configurations
        android_config = messaging.AndroidConfig(
            priority='high',
            collapse_key=collapse_key,
        )
        apns_config = messaging.APNSConfig(
            headers={'apns-collapse-id': collapse_key} if collapse_key else None,
            payload=messaging.APNSPayload(
                aps=messaging.Aps(
                    content_available=True if spec.is_data_only else None,
                    sound='default' if not spec.is_data_only else None,
                ),
            ),
        )

        notification_content = None
        if not spec.is_data_only:
            title = spec.render_title(locale)
            body = spec.render_body(params, locale)
            notification_content = messaging.Notification(
                title=title,
                body=body,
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
                    if not resp.success:
                        token = token_chunk[idx]
                        err = resp.exception
                        err_code = getattr(err, 'code', '') or str(err)

                        # Detect unregistered/invalid tokens for database purging
                        if isinstance(err, messaging.UnregisteredError) or 'UNREGISTERED' in str(err_code).upper() or 'INVALID_ARGUMENT' in str(err_code).upper():
                            logger.info("[FCM_TOKEN_UNREGISTERED] Token %s... marked for deletion: %s", token[:15], err)
                            overall_result.unregistered_tokens.append(token)
                        else:
                            logger.warning("[FCM_DELIVERY_ERROR] Token %s... error: %s", token[:15], err)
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
