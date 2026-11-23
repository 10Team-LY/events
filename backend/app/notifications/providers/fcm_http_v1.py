import base64
import json
import logging
import os
import socket
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Optional, Tuple
from django.conf import settings

from notifications.providers.push_base import PushProvider, PushMessage, SendResult

logger = logging.getLogger('notifications.fcm_http_v1')

FCM_SCOPES = ['https://www.googleapis.com/auth/firebase.messaging']


class FcmHttpV1Provider(PushProvider):
    """
    Direct Firebase Cloud Messaging HTTP v1 Provider Adapter.
    Uses Google OAuth2 Service Account authentication with cached token.
    Uses Python standard library urllib and PyJWT for zero-dependency execution across Docker containers.
    Handles automatic token refresh on expiry and on HTTP 401.
    Strictly classifies transient vs. permanent errors.
    """

    def __init__(self, credentials_path: Optional[str] = None):
        self.credentials_path = self._resolve_credentials_path(credentials_path)
        self.project_id: Optional[str] = None
        self._creds_data: Optional[dict] = None
        self._cached_access_token: Optional[str] = None
        self._token_expires_at: float = 0.0
        self._google_credentials = None
        self._auth_request = None
        self._init_credentials()

    def _resolve_credentials_path(self, explicit_path: Optional[str] = None) -> str:
        candidates = []
        if explicit_path:
            candidates.append(explicit_path)
        settings_path = getattr(settings, 'FIREBASE_CREDENTIALS_PATH', '')
        if settings_path:
            candidates.append(settings_path)
        candidates.append('/app/firebase-service-account.json')
        if hasattr(settings, 'BASE_DIR'):
            candidates.append(os.path.join(settings.BASE_DIR, 'firebase-service-account.json'))
            candidates.append(os.path.join(settings.BASE_DIR.parent, 'firebase-service-account.json'))

        for p in candidates:
            if p and os.path.exists(p):
                return p
        return explicit_path or settings_path or '/app/firebase-service-account.json'

    def _init_credentials(self) -> None:
        if not os.path.exists(self.credentials_path):
            logger.error("[FCM_V1_INIT_ERROR] Service account file not found at %s", self.credentials_path)
            return

        try:
            with open(self.credentials_path, 'r', encoding='utf-8') as f:
                self._creds_data = json.load(f)
            self.project_id = self._creds_data.get('project_id')

            # Attempt to use google-auth if installed
            try:
                from google.oauth2 import service_account
                import google.auth.transport.requests

                self._google_credentials = service_account.Credentials.from_service_account_info(
                    self._creds_data,
                    scopes=FCM_SCOPES,
                )
                self._auth_request = google.auth.transport.requests.Request()
            except ImportError:
                # google-auth not installed; will fall back to PyJWT + urllib
                self._google_credentials = None
                self._auth_request = None

            logger.info("[FCM_V1_INITIALIZED] Project ID: %s (credentials: %s)", self.project_id, self.credentials_path)
        except Exception as e:
            logger.error("[FCM_V1_INIT_FAILED] Failed loading credentials from %s: %s", self.credentials_path, e)

    def _get_access_token(self, force_refresh: bool = False) -> Optional[str]:
        now = time.time()
        # Return cached token if still valid (with 60-second safety buffer)
        if not force_refresh and self._cached_access_token and now < self._token_expires_at:
            return self._cached_access_token

        if not self._creds_data:
            self._init_credentials()
            if not self._creds_data:
                return None

        # Method 1: Use google-auth if available
        if self._google_credentials and self._auth_request:
            try:
                if force_refresh or not self._google_credentials.valid:
                    self._google_credentials.refresh(self._auth_request)
                token = self._google_credentials.token
                if token:
                    self._cached_access_token = token
                    self._token_expires_at = now + 3500  # Google tokens are typically valid 1 hour
                    return token
            except Exception as exc:
                logger.warning("[FCM_V1_GOOGLE_AUTH_REFRESH_WARN] google-auth refresh failed: %s. Trying JWT fallback.", exc)

        # Method 2: Pure Python / PyJWT + OpenSSL fallback + urllib.request token exchange
        try:
            client_email = self._creds_data.get('client_email')
            private_key = self._creds_data.get('private_key')
            token_uri = self._creds_data.get('token_uri', 'https://oauth2.googleapis.com/token')

            if not client_email or not private_key:
                logger.error("[FCM_V1_AUTH_ERROR] Missing client_email or private_key in service account JSON.")
                return None

            now_int = int(now)
            claims = {
                'iss': client_email,
                'sub': client_email,
                'aud': token_uri,
                'iat': now_int,
                'exp': now_int + 3600,
                'scope': ' '.join(FCM_SCOPES),
            }

            assertion = self._sign_jwt(claims, private_key)
            if not assertion:
                logger.error("[FCM_V1_AUTH_ERROR] Could not generate signed RS256 JWT assertion.")
                return None

            body = urllib.parse.urlencode({
                'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion': assertion,
            }).encode('utf-8')

            req = urllib.request.Request(
                token_uri,
                data=body,
                headers={
                    'Content-Type': 'application/x-www-form-urlencoded',
                    'User-Agent': 'GuestFlow/1.0',
                },
                method='POST',
            )

            timeout_seconds = getattr(settings, 'FCM_HTTP_TIMEOUT_SECONDS', 10.0)
            with urllib.request.urlopen(req, timeout=timeout_seconds) as resp:
                res_body = resp.read().decode('utf-8')
                token_data = json.loads(res_body)
                token = token_data.get('access_token')
                expires_in = int(token_data.get('expires_in', 3600))
                if token:
                    self._cached_access_token = token
                    self._token_expires_at = now + max(60, expires_in - 60)
                    return token
        except Exception as e:
            logger.error("[FCM_V1_AUTH_REFRESH_ERROR] Failed to obtain OAuth2 access token via JWT fallback: %s", e)

        return None

    def _sign_jwt(self, claims: dict, private_key_pem: str) -> Optional[str]:
        """
        Signs a JWT assertion using RS256.
        1. Tries PyJWT (if cryptography is available).
        2. Falls back to OpenSSL CLI (standard in Linux/Docker containers).
        """
        header = {'alg': 'RS256', 'typ': 'JWT'}

        # 1. Try PyJWT
        try:
            import jwt
            token = jwt.encode(claims, private_key_pem, algorithm='RS256', headers=header)
            if isinstance(token, bytes):
                token = token.decode('utf-8')
            return token
        except Exception as e:
            logger.info("[FCM_V1_PYJWT_NOTICE] PyJWT RS256 skipped (%s); trying OpenSSL CLI.", e)

        # 2. Try OpenSSL CLI fallback
        try:
            header_json = json.dumps(header, separators=(',', ':')).encode('utf-8')
            claims_json = json.dumps(claims, separators=(',', ':')).encode('utf-8')

            header_b64 = base64.urlsafe_b64encode(header_json).decode('ascii').rstrip('=')
            claims_b64 = base64.urlsafe_b64encode(claims_json).decode('ascii').rstrip('=')
            signing_input = f"{header_b64}.{claims_b64}".encode('ascii')

            with tempfile.NamedTemporaryFile('w', suffix='.pem', delete=False) as f:
                f.write(private_key_pem)
                key_path = f.name

            try:
                proc = subprocess.run(
                    ['openssl', 'dgst', '-sha256', '-sign', key_path],
                    input=signing_input,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    check=True,
                    timeout=5,
                )
                raw_sig = proc.stdout
                sig_b64 = base64.urlsafe_b64encode(raw_sig).decode('ascii').rstrip('=')
                logger.info("[FCM_V1_OPENSSL_SUCCESS] Successfully signed RS256 assertion via OpenSSL CLI.")
                return f"{header_b64}.{claims_b64}.{sig_b64}"
            finally:
                try:
                    os.remove(key_path)
                except OSError:
                    pass
        except Exception as e:
            logger.error("[FCM_V1_OPENSSL_ERROR] OpenSSL signing failed: %s", e)

        return None

    def send(self, message: PushMessage) -> SendResult:
        if not self.project_id:
            self._init_credentials()
            if not self.project_id:
                return SendResult(
                    success=False,
                    error_code='CREDENTIALS_MISSING',
                    error_message=f"Missing service account credentials at {self.credentials_path}",
                    is_transient=False,
                )

        token = self._get_access_token()
        if not token:
            return SendResult(
                success=False,
                error_code='AUTH_TOKEN_FAILED',
                error_message="Could not obtain Google OAuth2 access token",
                is_transient=True,
            )

        url = f"https://fcm.googleapis.com/v1/projects/{self.project_id}/messages:send"
        payload = self._build_payload(message)

        return self._execute_send(url, payload, token, is_retry_after_401=False)

    def _build_payload(self, message: PushMessage) -> dict:
        msg: dict = {
            'token': message.device_token,
            'data': message.data or {},
        }

        # Notification display block (for visible banners)
        if message.title or message.body:
            msg['notification'] = {
                'title': message.title or '',
                'body': message.body or '',
            }

        # Android-specific configuration
        android_priority = 'HIGH' if message.priority == 'high' else 'NORMAL'
        android_cfg: dict = {
            'priority': android_priority,
            'ttl': f"{max(0, message.ttl_seconds)}s",
        }
        if message.collapse_key:
            android_cfg['collapse_key'] = message.collapse_key

        if message.title or message.body:
            android_cfg['notification'] = {
                'channel_id': message.channel_id,
                'default_sound': True,
                'default_vibrate_timings': True,
                'notification_priority': 'PRIORITY_MAX' if message.priority == 'high' else 'PRIORITY_DEFAULT',
                'visibility': 'PUBLIC',
            }
        msg['android'] = android_cfg

        # iOS APNs configuration
        apns_headers: dict = {
            'apns-expiration': str(int(time.time()) + max(0, message.ttl_seconds)),
            'apns-priority': '10' if message.priority == 'high' else '5',
        }
        if message.collapse_key:
            apns_headers['apns-collapse-id'] = message.collapse_key

        aps_dict: dict = {'content-available': 1}
        if message.title or message.body:
            aps_dict['alert'] = {
                'title': message.title or '',
                'body': message.body or '',
            }
            aps_dict['sound'] = 'default'

        msg['apns'] = {
            'headers': apns_headers,
            'payload': {'aps': aps_dict},
        }

        return {'message': msg}

    def _execute_send(
        self,
        url: str,
        payload: dict,
        token: str,
        is_retry_after_401: bool = False,
    ) -> SendResult:
        headers = {
            'Authorization': f'Bearer {token}',
            'Content-Type': 'application/json; UTF-8',
            'User-Agent': 'GuestFlow/1.0',
        }

        timeout_seconds = getattr(settings, 'FCM_HTTP_TIMEOUT_SECONDS', 8.0)
        data = json.dumps(payload).encode('utf-8')

        req = urllib.request.Request(
            url,
            data=data,
            headers=headers,
            method='POST',
        )

        try:
            with urllib.request.urlopen(req, timeout=timeout_seconds) as response:
                status_code = getattr(response, 'status', 200)
                res_body = response.read().decode('utf-8', errors='replace')
                msg_name = ''
                if res_body:
                    try:
                        res_data = json.loads(res_body)
                        msg_name = res_data.get('name', '')
                    except Exception:
                        pass
                logger.info("[PUSH_SENT] FCM delivery successful: %s", msg_name)
                return SendResult(
                    success=True,
                    provider_message_id=msg_name,
                )

        except urllib.error.HTTPError as http_err:
            status_code = http_err.code
            raw_body = http_err.read().decode('utf-8', errors='replace')
            error_data = {}
            if raw_body:
                try:
                    error_data = json.loads(raw_body)
                except Exception:
                    pass

            # 2. Token Expired (401 Unauthorized) -> Refresh token once and retry
            if status_code == 401 and not is_retry_after_401:
                logger.info("[FCM_V1_401] Access token expired or invalid; refreshing OAuth2 token and retrying once.")
                fresh_token = self._get_access_token(force_refresh=True)
                if fresh_token:
                    return self._execute_send(url, payload, fresh_token, is_retry_after_401=True)

            retry_after: Optional[int] = None
            if hasattr(http_err, 'headers') and http_err.headers and 'Retry-After' in http_err.headers:
                try:
                    retry_after = int(http_err.headers['Retry-After'])
                except (ValueError, TypeError):
                    retry_after = None

            return self._classify_error_data(status_code, error_data, raw_body, retry_after)

        except urllib.error.URLError as url_err:
            logger.warning("[PUSH_SENDING_NETWORK_ERROR] Network failure connecting to FCM: %s", url_err)
            return SendResult(
                success=False,
                error_code='NETWORK_TIMEOUT',
                error_message=str(url_err.reason),
                is_transient=True,
            )
        except (TimeoutError, socket.timeout) as exc:
            logger.warning("[PUSH_SENDING_TIMEOUT] Connection timed out: %s", exc)
            return SendResult(
                success=False,
                error_code='NETWORK_TIMEOUT',
                error_message=str(exc),
                is_transient=True,
            )
        except Exception as exc:
            logger.error("[PUSH_SENDING_EXCEPTION] Unexpected error connecting to FCM: %s", exc)
            return SendResult(
                success=False,
                error_code='UNEXPECTED_CLIENT_ERROR',
                error_message=str(exc),
                is_transient=True,
            )

    def _classify_error_data(
        self,
        status_code: int,
        error_data: dict,
        raw_body: str,
        retry_after: Optional[int] = None,
    ) -> SendResult:
        fcm_error = error_data.get('error', {}) if isinstance(error_data, dict) else {}
        fcm_status = fcm_error.get('status', f'HTTP_{status_code}')
        fcm_message = fcm_error.get('message', raw_body[:255] if raw_body else f'HTTP {status_code}')

        # Extract nested errorCode if present in details
        error_code = fcm_status
        for detail in fcm_error.get('details', []):
            if isinstance(detail, dict) and 'errorCode' in detail:
                error_code = detail['errorCode']
                break

        # Rate Limit / Quota Exceeded (429) -> Transient
        if status_code == 429 or error_code == 'QUOTA_EXCEEDED':
            return SendResult(
                success=False,
                error_code='QUOTA_EXCEEDED',
                error_message=fcm_message,
                is_transient=True,
                retry_after_seconds=retry_after or 10,
            )

        # Upstream / Server Transient Errors (5xx, UNAVAILABLE, INTERNAL) -> Transient
        if status_code in (500, 502, 503, 504) or error_code in ('UNAVAILABLE', 'INTERNAL'):
            return SendResult(
                success=False,
                error_code=error_code,
                error_message=fcm_message,
                is_transient=True,
                retry_after_seconds=retry_after,
            )

        # Unregistered / Not Found Device Token -> Permanent + Deactivate Token
        if error_code in ('UNREGISTERED', 'NOT_FOUND') or 'not found' in fcm_message.lower():
            return SendResult(
                success=False,
                error_code='UNREGISTERED',
                error_message=fcm_message,
                is_transient=False,
                should_deactivate_token=True,
            )

        # Invalid Argument (Check if token is malformed) -> Permanent
        if error_code == 'INVALID_ARGUMENT':
            is_token_malformed = any(
                keyword in fcm_message.lower() for keyword in ('token', 'registration', 'recipient')
            )
            return SendResult(
                success=False,
                error_code='INVALID_ARGUMENT',
                error_message=fcm_message,
                is_transient=False,
                should_deactivate_token=is_token_malformed,
            )

        # Credentials / Project Mismatch -> Permanent
        if error_code == 'SENDER_ID_MISMATCH':
            return SendResult(
                success=False,
                error_code='SENDER_ID_MISMATCH',
                error_message=fcm_message,
                is_transient=False,
            )

        # Default fallback for other 4xx client errors
        return SendResult(
            success=False,
            error_code=error_code,
            error_message=fcm_message,
            is_transient=False,
        )
