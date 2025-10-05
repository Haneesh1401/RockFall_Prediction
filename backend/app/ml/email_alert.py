import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
import logging
from typing import List, Optional
import os

# Set up logging
logger = logging.getLogger(__name__)

class EmailAlert:
    def __init__(self, smtp_server: str = "smtp.gmail.com", smtp_port: int = 587,
                 sender_email: str = None, sender_password: str = None):
        """
        Initialize the EmailAlert class with SMTP settings.

        Args:
            smtp_server (str): SMTP server address (default: Gmail)
            smtp_port (int): SMTP port (default: 587 for TLS)
            sender_email (str): Sender's email address
            sender_password (str): Sender's email password or app password
        """
        self.smtp_server = smtp_server
        self.smtp_port = smtp_port
        self.sender_email = sender_email
        self.sender_password = sender_password

    def send_alert(self, recipient_emails: List[str], subject: str, message: str) -> bool:
        """
        Send an email alert to one or more recipients.

        Args:
            recipient_emails (List[str]): List of recipient email addresses
            subject (str): Email subject
            message (str): Email body message

        Returns:
            bool: True if email sent successfully, False otherwise
        """
        if not self.sender_email or not self.sender_password:
            logger.error("Sender email and password must be set before sending alerts.")
            return False

        try:
            # Create message
            msg = MIMEMultipart()
            msg['From'] = self.sender_email
            msg['To'] = ', '.join(recipient_emails)
            msg['Subject'] = subject

            # Add body to email
            msg.attach(MIMEText(message, 'plain'))

            # Create SMTP session
            server = smtplib.SMTP(self.smtp_server, self.smtp_port)
            server.starttls()  # Enable TLS

            # Login to the server
            server.login(self.sender_email, self.sender_password)

            # Send email
            text = msg.as_string()
            server.sendmail(self.sender_email, recipient_emails, text)

            # Close the connection
            server.quit()

            logger.info(f"Alert email sent successfully to {recipient_emails}")
            return True

        except Exception as e:
            logger.error(f"Failed to send alert email: {str(e)}")
            return False

def send_rockfall_alert(email_alert: EmailAlert, recipient_emails: List[str],
                       sensor_id: str, risk_probability: float,
                       threshold: float = 0.7) -> bool:
    """
    Send a rockfall prediction alert if risk probability exceeds threshold.

    Args:
        email_alert (EmailAlert): EmailAlert instance
        recipient_emails (List[str]): List of recipient email addresses
        sensor_id (str): Sensor ID
        risk_probability (float): Predicted risk probability (0-1)
        threshold (float): Risk threshold to trigger alert (default: 0.7)

    Returns:
        bool: True if alert sent or not needed, False if sending failed
    """
    if risk_probability >= threshold:
        subject = f"Rockfall Risk Alert - Sensor {sensor_id}"
        message = f"""
        ALERT: High Rockfall Risk Detected!

        Sensor ID: {sensor_id}
        Risk Probability: {risk_probability:.3f}
        Threshold: {threshold}

        Please take immediate precautions and monitor the area closely.

        This is an automated alert from the Rockfall Prediction System.
        """

        success = email_alert.send_alert(recipient_emails, subject, message)
        if success:
            logger.info(f"Rockfall alert sent for sensor {sensor_id} with risk {risk_probability:.3f}")
        return success
    else:
        logger.info(f"No alert needed for sensor {sensor_id} with risk {risk_probability:.3f}")
        return True

# Example usage
if __name__ == "__main__":
    # Load credentials from environment variables
    # Set EMAIL_USER and EMAIL_PASS environment variables
    # For Gmail, use an app password for EMAIL_PASS
    # See: https://support.google.com/accounts/answer/185833

    SENDER_EMAIL = os.environ.get("EMAIL_USER", "haneesh.bhh@gmail.com")
    SENDER_PASSWORD = os.environ.get("EMAIL_PASS", "qveq gzgo ouec buuz")

    # Initialize email alert
    email_alert = EmailAlert(sender_email=SENDER_EMAIL, sender_password=SENDER_PASSWORD)

    # Example alert data
    recipient_emails = ["shriyarao2024@gmail.com", "haneesh.bhh.2006@gmail.com"]
    sensor_id = "sensor_001"
    risk_probability = 0.85  # High risk example

    # Send alert
    success = send_rockfall_alert(email_alert, recipient_emails, sensor_id, risk_probability)
    if success:
        print("Alert sent successfully!")
    else:
        print("Failed to send alert.")
