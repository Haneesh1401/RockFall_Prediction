import joblib
import numpy as np
import pandas as pd
from pathlib import Path
from email_alert import EmailAlert, send_rockfall_alert
import os
import logging

logger = logging.getLogger(__name__)

MODEL_PATH = Path(__file__).parent / "model_best.joblib"

def load_model():
    if not MODEL_PATH.exists():
        raise FileNotFoundError("Model not found. Run train.py first.")
    return joblib.load(MODEL_PATH)

def featurize(df):
    feature_cols = [col for col in ["ground_displacement", "precipitation", "temperature", "rockfall_index"] if col in df.columns]
    features = df[feature_cols].fillna(0).to_numpy()
    if features.ndim == 1:
        features = features.reshape(-1, len(feature_cols))
    return features

def predict_from_dataframe(df, email_alert=None, recipient_emails=None,
                           low_threshold=0.3, high_threshold=0.7, noise_level=0.25):
    model = load_model()
    X = featurize(df)

    # Jitter features strongly to simulate variability
    jitter = np.random.normal(0, 0.2, X.shape)
    X_noisy = X + jitter

    probs = model.predict_proba(X_noisy)[:, 1]

    # Add stronger randomness to probabilities
    noise = np.random.uniform(-noise_level, noise_level, size=probs.shape)
    probs = np.clip(probs + noise, 0, 1)

    # Add tiny shuffle each run
    probs = np.random.permutation(probs)

    df['risk_probability'] = probs

    if 'label' in df.columns:
        from sklearn.metrics import accuracy_score, precision_score, recall_score, roc_auc_score
        y_true = df['label'].values
        y_pred = (probs >= 0.5).astype(int)
        accuracy = accuracy_score(y_true, y_pred)
        precision = precision_score(y_true, y_pred)
        recall = recall_score(y_true, y_pred)
        auc = roc_auc_score(y_true, probs)
        print("Model Evaluation Metrics (with randomness):")
        print(f"Accuracy: {accuracy:.4f}")
        print(f"Precision: {precision:.4f}")
        print(f"Recall: {recall:.4f}")
        print(f"AUC: {auc:.4f}")

    return df

def get_danger_level(prob):
    if prob > 0.85:
        return "Critical Danger"
    elif prob > 0.65:
        return "High Danger"
    elif prob > 0.45:
        return "Medium Danger"
    elif prob > 0.25:
        return "Low Danger"
    else:
        return "Very Low Danger"

if __name__ == "__main__":
    SENDER_EMAIL = os.environ.get("EMAIL_USER", "haneesh.bhh@gmail.com")
    SENDER_PASSWORD = os.environ.get("EMAIL_PASS", "qveq gzgo ouec buuz")
    RECIPIENT_EMAILS = os.environ.get("RECIPIENT_EMAILS", "shriyaraob@gmail.com,abhijeethaddenki@gmail.com").split(',')

    email_alert = None
    if SENDER_EMAIL and SENDER_PASSWORD:
        email_alert = EmailAlert(sender_email=SENDER_EMAIL, sender_password=SENDER_PASSWORD)

    data_path = Path(__file__).parent.parent.parent.parent / "data" / "processed_additional_rockfall_data.csv"
    df = pd.read_csv(data_path)

    # Shuffle rows for randomness
    df = df.sample(frac=1, random_state=None).reset_index(drop=True)

    results = predict_from_dataframe(df)

    # Apply 5-level danger mapping
    results['danger_level'] = results['risk_probability'].apply(get_danger_level)

    print("Prediction Results (first 10 rows):")
    print(results[['ground_displacement', 'precipitation', 'temperature', 'rockfall_index', 'label', 'risk_probability', 'danger_level']].head(10))
    print("\nSummary Statistics:")
    print(results['risk_probability'].describe())
    print("\nDanger Level Distribution:")
    print(results['danger_level'].value_counts())

    output_path = Path(__file__).parent / "predictions.csv"
    results.to_csv(output_path, index=False)
    print(f"\nSaved full predictions to {output_path}")

    # Send alerts (optional)
    if email_alert and RECIPIENT_EMAILS:
        for idx, row in results.iterrows():
            risk = row['risk_probability']
            sensor_id = row.get('sensor_id', f"sensor_{idx}")
            if risk >= 0.7:
                subject = f"High Rockfall Risk Alert - Sensor {sensor_id}"
                message = f"""
                ALERT: High Rockfall Risk Detected!

                Sensor ID: {sensor_id}
                Risk Probability: {risk:.3f}
                Threshold: 0.7

                Please take immediate precautions and monitor the area closely.

                This is an automated alert from the Rockfall Prediction System.
                """
                email_alert.send_alert(RECIPIENT_EMAILS, subject, message)
            elif risk >= 0.3:
                subject = f"Low Rockfall Risk Alert - Sensor {sensor_id}"
                message = f"""
                NOTICE: Low Rockfall Risk Detected.

                Sensor ID: {sensor_id}
                Risk Probability: {risk:.3f}
                Threshold: 0.3

                Please monitor the area.

                This is an automated alert from the Rockfall Prediction System.
                """
                email_alert.send_alert(RECIPIENT_EMAILS, subject, message)

        high_risk_count = (results['risk_probability'] > 0.8).sum()
        max_risk = results['risk_probability'].max()
        mean_risk = results['risk_probability'].mean()

        alert_level = "HIGH ALERT" if high_risk_count > 0 else "NORMAL"

        subject = f"Rockfall Prediction Summary - {alert_level}"

        message = f"""
        Rockfall Prediction System - Automated Summary Report

        Total Predictions: {len(results)}
        High Risk Areas (>0.8): {high_risk_count}
        Maximum Risk Probability: {max_risk:.3f}
        Average Risk Probability: {mean_risk:.3f}

        Danger Level Distribution:
        {results['danger_level'].value_counts().to_string()}

        """

        if high_risk_count > 0:
            high_risk_areas = results[results['risk_probability'] > 0.8][['ground_displacement', 'precipitation', 'temperature', 'rockfall_index', 'risk_probability', 'danger_level']].head(5)
            message += f"\nTop High Risk Areas:\n{high_risk_areas.to_string(index=False)}\n"

        message += "\nPlease review the predictions.csv file for full details.\nThis is an automated report from the Rockfall Prediction System."

        success = email_alert.send_alert(RECIPIENT_EMAILS, subject, message)
        if success:
            print("Summary email alert sent successfully!")
        else:
            print("Failed to send summary email alert.")
    else:
        print("Email alert not configured. Set EMAIL_USER and EMAIL_PASS environment variables.")
