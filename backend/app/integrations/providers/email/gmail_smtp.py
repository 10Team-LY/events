import smtplib
import logging
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from integrations.utils.config import IntegrationConfig

logger = logging.getLogger(__name__)

class GmailSMTPProvider:
    def __init__(self, config=None):
        if config is None:
            config = IntegrationConfig.get_email_config()
        self.host = config['host']
        self.port = config['port']
        self.username = config['username']
        self.password = config['password']
        self.use_tls = config['use_tls']
        self.default_from = config['default_from']

    def _get_connection(self):
        try:
            server = smtplib.SMTP(self.host, self.port)
            if self.use_tls:
                server.starttls()
            server.login(self.username, self.password)
            return server
        except Exception as e:
            logger.error(f"Failed to connect to SMTP server: {e}")
            raise

    def send_email(self, to, subject, body, html_body=None):
        msg = MIMEMultipart('alternative')
        msg['Subject'] = subject
        msg['From'] = self.default_from
        msg['To'] = to

        if body:
            msg.attach(MIMEText(body, 'plain'))
        if html_body:
            msg.attach(MIMEText(html_body, 'html'))

        try:
            with self._get_connection() as server:
                server.sendmail(self.default_from, [to], msg.as_string())
                logger.info(f"Email sent to {to}")
        except Exception as e:
            logger.error(f"Error sending email to {to}: {e}")
            raise
