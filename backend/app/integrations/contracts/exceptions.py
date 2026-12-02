class IntegrationError(Exception):
    """Base domain exception for external integration ports and adapters."""

    def __init__(self, message: str, *, code: str = 'integration_error', transient: bool = False):
        super().__init__(message)
        self.code = code
        self.transient = transient


class MessagingConfigurationError(IntegrationError):
    """Raised when a messaging adapter lacks required credentials or configuration."""

    def __init__(self, message: str, *, code: str = 'messaging_not_configured'):
        super().__init__(message, code=code, transient=False)


class MessagingTransientError(IntegrationError):
    """Raised on transient transport/rate-limit/gateway failures eligible for retry."""

    def __init__(self, message: str, *, code: str = 'transient_error'):
        super().__init__(message, code=code, transient=True)


class MessagingPermanentError(IntegrationError):
    """Raised on non-retryable validation/auth/template/recipient errors."""

    def __init__(self, message: str, *, code: str = 'permanent_error'):
        super().__init__(message, code=code, transient=False)


class WebhookSignatureError(IntegrationError):
    """Raised when an incoming provider webhook fails cryptographic verification."""

    def __init__(self, message: str = 'Invalid webhook signature.', *, code: str = 'invalid_signature'):
        super().__init__(message, code=code, transient=False)
