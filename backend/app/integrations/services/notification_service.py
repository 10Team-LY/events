import logging
from integrations.providers.email.gmail_smtp import GmailSMTPProvider
from integrations.providers.sms.mock_sms import MockSMSProvider

logger = logging.getLogger(__name__)

class NotificationService:
    _email_provider = None
    _sms_provider = None

    @classmethod
    def get_email_provider(cls):
        if cls._email_provider is None:
            cls._email_provider = GmailSMTPProvider()
        return cls._email_provider

    @classmethod
    def get_sms_provider(cls):
        if cls._sms_provider is None:
            # User noted Twilio will be used later, keeping this as Mock for now
            cls._sms_provider = MockSMSProvider()
        return cls._sms_provider

    @classmethod
    def send_email_otp(cls, email, code, validity_minutes):
        subject = "Your Verification Code"
        body = f"Your one-time password (OTP) is: {code}\nThis code is valid for {validity_minutes} minutes."
        
        try:
            provider = cls.get_email_provider()
            provider.send_email(email, subject, body)
            return True
        except Exception as e:
            logger.error(f"Failed to send email OTP: {e}")
            return False

    @classmethod
    def send_sms_otp(cls, phone, code, validity_minutes):
        message = f"Your one-time password (OTP) is: {code}. Valid for {validity_minutes} minutes."
        try:
            provider = cls.get_sms_provider()
            provider.send_sms(phone, message)
            return True
        except Exception as e:
            logger.error(f"Failed to send SMS OTP: {e}")
            return False
