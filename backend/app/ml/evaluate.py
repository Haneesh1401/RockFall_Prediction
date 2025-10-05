import joblib
import numpy as np
import pandas as pd
from sklearn.metrics import accuracy_score, precision_score, recall_score, roc_auc_score
from pathlib import Path
from data_loader import generate_synthetic_data

MODEL_PATH = Path(__file__).parent / "model_best.joblib"

def load_model():
    if not MODEL_PATH.exists():
        raise FileNotFoundError("Model not found. Run train.py first.")
    model = joblib.load(MODEL_PATH)
    return model

def evaluate_model(test_df):
    model = load_model()
    X = test_df[["displacement", "pore_pressure", "strain", "rainfall", "temperature"]].values
    y_true = test_df["label"].values
    y_pred = model.predict(X)
    y_prob = model.predict_proba(X)[:, 1]

    accuracy = accuracy_score(y_true, y_pred)
    precision = precision_score(y_true, y_pred)
    recall = recall_score(y_true, y_pred)
    auc = roc_auc_score(y_true, y_prob)

    print("Model Evaluation Metrics:")
    print(f"Accuracy: {accuracy:.4f}")
    print(f"Precision: {precision:.4f}")
    print(f"Recall: {recall:.4f}")
    print(f"AUC: {auc:.4f}")

    return {
        "accuracy": accuracy,
        "precision": precision,
        "recall": recall,
        "auc": auc
    }

if __name__ == "__main__":
    # Generate test data
    test_df = generate_synthetic_data(500)
    metrics = evaluate_model(test_df)
    import pandas as pd
    df_metrics = pd.DataFrame([metrics])
    print("\nEvaluation Metrics Summary:")
    print(df_metrics)
    output_path = Path(__file__).parent / "evaluation_metrics.csv"
    df_metrics.to_csv(output_path, index=False)
    print(f"\nSaved evaluation metrics to {output_path}")
