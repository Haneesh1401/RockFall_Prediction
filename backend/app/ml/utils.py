import logging
import joblib
from pathlib import Path

MODEL_PATH = Path(__file__).parent / "model_xgb.joblib"

def setup_logging():
    """
    Set up logging for the application.
    """
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s - %(levelname)s - %(message)s'
    )
    return logging.getLogger(__name__)

def save_model(model, filepath=MODEL_PATH):
    """
    Save the trained model to disk.
    """
    joblib.dump(model, filepath)
    print(f"Model saved to {filepath}")

def load_model(filepath=MODEL_PATH):
    """
    Load the trained model from disk.
    """
    if not filepath.exists():
        raise FileNotFoundError(f"Model not found at {filepath}")
    model = joblib.load(filepath)
    print(f"Model loaded from {filepath}")
    return model

def calculate_risk_score(displacement, pore_pressure, strain, rainfall, temperature):
    """
    Calculate a simple risk score based on thresholds.
    """
    score = 0
    if displacement > 0.8:
        score += 1
    if pore_pressure > 140:
        score += 1
    if strain > 0.015:
        score += 1
    if rainfall > 10:
        score += 1
    if temperature > 30:
        score += 1
    return score

if __name__ == "__main__":
    logger = setup_logging()
    logger.info("Utils module loaded.")
