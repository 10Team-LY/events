import logging

logger = logging.getLogger(__name__)

class MockSMSProvider:
    def __init__(self, config=None):
        pass

    def send_sms(self, phone_number, message):
        """
        Mock implementation that simply logs the SMS message instead of sending it.
        """
        logger.info(f"--- MOCK SMS SENT to {phone_number} ---")
        logger.info(f"Message: {message}")
        logger.info(f"----------------------------------------")
