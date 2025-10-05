import unittest
import requests
import subprocess
import time
import threading
from unittest.mock import patch

BACKEND_URL = "http://localhost:8000"

def start_backend():
    # Start the backend server
    subprocess.run(["python", "backend/app/main.py"])

class TestRockfallAPI(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        # Start backend server in a separate thread
        cls.backend_thread = threading.Thread(target=start_backend, daemon=True)
        cls.backend_thread.start()
        # Wait for server to start
        time.sleep(5)

    def test_health_endpoint(self):
        response = requests.get(f"{BACKEND_URL}/health")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), {"status": "ok"})

    def test_predict_endpoint(self):
        payload = {
            "sensor_id": "sensor_1",
            "timestamp": "2023-01-01T00:00:00Z",
            "displacement": 0.1,
            "pore_pressure": 0.2,
            "strain": 0.3,
            "rainfall_last_24h": 5.0,
            "temperature": 25.0
        }
        response = requests.post(f"{BACKEND_URL}/predict", json=payload)
        self.assertEqual(response.status_code, 200)
        json_data = response.json()
        self.assertIn("sensor_id", json_data)
        self.assertIn("risk_probability", json_data)
        self.assertEqual(json_data["sensor_id"], "sensor_1")
        self.assertIsInstance(json_data["risk_probability"], float)

    @patch("backend.app.main.send_rockfall_alert")
    def test_email_alert_triggered_on_high_risk(self, mock_send_alert):
        # Mock the send_rockfall_alert to always return True
        mock_send_alert.return_value = True

        payload = {
            "sensor_id": "sensor_high_risk",
            "timestamp": "2023-01-01T00:00:00Z",
            "displacement": 1.0,
            "pore_pressure": 150.0,
            "strain": 0.02,
            "rainfall_last_24h": 20.0,
            "temperature": 35.0
        }
        response = requests.post(f"{BACKEND_URL}/predict", json=payload)
        self.assertEqual(response.status_code, 200)
        json_data = response.json()
        self.assertEqual(json_data["sensor_id"], "sensor_high_risk")
        self.assertIsInstance(json_data["risk_probability"], float)
        # Assert that email alert was triggered
        mock_send_alert.assert_called_once()

    @patch("backend.app.main.send_rockfall_alert")
    def test_email_alert_not_triggered_on_low_risk(self, mock_send_alert):
        # Mock the send_rockfall_alert to always return True
        mock_send_alert.return_value = True

        payload = {
            "sensor_id": "sensor_low_risk",
            "timestamp": "2023-01-01T00:00:00Z",
            "displacement": 0.0,
            "pore_pressure": 0.0,
            "strain": 0.0,
            "rainfall_last_24h": 0.0,
            "temperature": 0.0
        }
        response = requests.post(f"{BACKEND_URL}/predict", json=payload)
        self.assertEqual(response.status_code, 200)
        json_data = response.json()
        self.assertEqual(json_data["sensor_id"], "sensor_low_risk")
        self.assertIsInstance(json_data["risk_probability"], float)
        # Assert that email alert was not triggered
        mock_send_alert.assert_not_called()

if __name__ == "__main__":
    unittest.main()
