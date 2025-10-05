from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import Optional, List
import joblib
import numpy as np
from pathlib import Path
import uvicorn
import os

from ml.email_alert import EmailAlert, send_rockfall_alert

MODEL_PATH = Path(__file__).parent / "ml" / "model_best.joblib"

# ------------------------
# Pydantic model
# ------------------------
class SensorPayload(BaseModel):
    sensor_id: str
    timestamp: str
    ground_displacement: float
    precipitation: float
    temperature: float
    rockfall_index: float
    lat: Optional[float] = None
    lon: Optional[float] = None

class Report(BaseModel):
    mine_name: str
    latitude: float
    longitude: float
    description: Optional[str] = None

# ------------------------
# Load model
# ------------------------
MODEL = None
EMAIL_ALERT = None

# In-memory storage for reports
REPORTS: List[Report] = []

def load_model():
    if not MODEL_PATH.exists():
        raise FileNotFoundError("Model not found. Run backend/app/ml/train.py first.")
    model = joblib.load(MODEL_PATH)
    return model

def setup_email_alert():
    # Load credentials from environment variables
    sender_email = os.environ.get("EMAIL_USER")
    sender_password = os.environ.get("EMAIL_PASS")
    if not sender_email or not sender_password:
        print("Warning: EMAIL_USER and EMAIL_PASS environment variables not set. Email alerts will not work.")
        return None
    return EmailAlert(sender_email=sender_email, sender_password=sender_password)

# ------------------------
# FastAPI app
# ------------------------
app = FastAPI(title="Rockfall Predictor (Starter)")

@app.on_event("startup")
def startup_event():
    global MODEL, EMAIL_ALERT
    try:
        MODEL = load_model()
        print("Loaded model:", MODEL_PATH)
    except Exception as e:
        print("Warning: could not load model at startup:", e)
        MODEL = None
    EMAIL_ALERT = setup_email_alert()

# ------------------------
# Feature extraction
# ------------------------
def featurize(payload: SensorPayload):
    return np.array([
        payload.ground_displacement,
        payload.precipitation,
        payload.temperature,
        payload.rockfall_index
    ]).reshape(1, -1)

# ------------------------
# Endpoints
# ------------------------
@app.post("/predict")
def predict(payload: SensorPayload):
    if MODEL is None:
        return {"error": "Model not available. Train the model first."}
    x = featurize(payload)
    # Convert NumPy float to Python float
    prob = float(MODEL.predict_proba(x)[0, 1])

    # Send email alert if risk is high
    recipient_emails = ["shriyarao2024@gmail.com"]
    if EMAIL_ALERT:
        send_rockfall_alert(EMAIL_ALERT, recipient_emails, payload.sensor_id, prob)
    else:
        print(f"Warning: Email alert not configured. Risk {prob:.3f} detected but no alert sent.")

    return {"sensor_id": payload.sensor_id, "risk_probability": prob}

@app.get("/health")
def health():
    return {"status": "ok"}

# New endpoints for reports
@app.post("/reports")
def add_report(report: Report):
    REPORTS.append(report)
    return {"message": "Report added successfully."}

@app.get("/reports")
def get_reports():
    return REPORTS

# ------------------------
# Run server
# ------------------------
if __name__ == '__main__':
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
