from django.db import connection
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import AuthenticationFailed


class TenantJWTAuthentication(JWTAuthentication):
    """
    Every Postgres schema (including 'public') has its own, completely
    separate accounts_user table. A User with pk=7 in the "acme" schema
    and a User with pk=7 in the "beta" schema are two unrelated people
    who just happen to share a primary key. A plain JWT only carries a
    user id, so without this check a token minted on one tenant's domain
    could authenticate as a DIFFERENT, unrelated person if it were ever
    replayed against another tenant's domain.

    We embed the schema_name the token was issued for (see
    accounts.serializers.CustomTokenObtainPairSerializer.get_token) and
    reject the token if it doesn't match the schema TenantMainMiddleware
    already resolved for the CURRENT request (available as
    connection.schema_name, since MIDDLEWARE runs before authentication).
    """

    def get_validated_token(self, raw_token):
        validated_token = super().get_validated_token(raw_token)
        token_schema = validated_token.get('schema_name')
        current_schema = getattr(connection, 'schema_name', None)

        # If request is on a public endpoint (e.g. /api/public/accounts/me/ or /api/accounts/me/)
        # and current_schema is 'public', but the token was issued for a specific tenant schema,
        # switch connection to that tenant schema so the tenant user can be loaded and authenticated.
        if current_schema == 'public' and token_schema and token_schema != 'public':
            from tenants.models import Client
            tenant = Client.objects.filter(schema_name=token_schema).first()
            if tenant:
                if getattr(tenant, 'deletion_requested_at', None) is not None:
                    raise AuthenticationFailed(
                        'This workspace is unavailable.',
                        code='token_revoked',
                    )
                connection.set_tenant(tenant)
                current_schema = token_schema
        elif current_schema and current_schema != 'public':
            tenant = getattr(connection, 'tenant', None)
            if tenant and getattr(tenant, 'deletion_requested_at', None) is not None:
                raise AuthenticationFailed(
                    'This workspace is unavailable.',
                    code='token_revoked',
                )

        if token_schema != current_schema:
            raise AuthenticationFailed(
                'This token was not issued for this tenant.',
                code='tenant_mismatch',
            )
        return validated_token

    def authenticate(self, request):
        result = super().authenticate(request)
        if result is not None:
            user, validated_token = result
            if not user.is_active:
                raise AuthenticationFailed(
                    'This user account is inactive or has been disabled.',
                    code='user_inactive',
                )

            token_version = validated_token.get('token_version', 1)
            user_token_version = getattr(user, 'token_version', 1)
            if token_version < user_token_version:
                raise AuthenticationFailed(
                    'This session has been revoked. Please log in again.',
                    code='token_revoked',
                )

            if hasattr(connection, 'tenant') and connection.tenant:
                request.tenant = connection.tenant
        return result
