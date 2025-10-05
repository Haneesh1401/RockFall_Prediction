import numpy as np
import pandas as pd
from xgboost import XGBClassifier
from sklearn.ensemble import RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import roc_auc_score, accuracy_score, classification_report, confusion_matrix, f1_score, matthews_corrcoef
from sklearn.model_selection import train_test_split, cross_val_score, StratifiedKFold, GridSearchCV
from imblearn.over_sampling import SMOTE
import joblib
import random
from pathlib import Path
import matplotlib.pyplot as plt
import seaborn as sns

OUT = Path(__file__).parent
MODEL_OUT = OUT / "model_best.joblib"
DATA_PATH = Path(__file__).parent.parent.parent.parent / "data" / "processed_rockfall_data.csv"
ADDITIONAL_DATA_PATH = Path(__file__).parent.parent.parent.parent / "data" / "processed_additional_rockfall_data.csv"

def load_data():
    if not DATA_PATH.exists():
        raise FileNotFoundError(f"Data file not found: {DATA_PATH}")
    df1 = pd.read_csv(DATA_PATH)

    if ADDITIONAL_DATA_PATH.exists():
        df2 = pd.read_csv(ADDITIONAL_DATA_PATH)
        df = pd.concat([df1, df2], ignore_index=True)
        print(f"Combined dataset shape: {df.shape}")
    else:
        df = df1
        print(f"Using only primary dataset, shape: {df.shape}")

    # Select relevant features dynamically based on columns present
    possible_features = ["ground_displacement", "precipitation", "temperature", "rockfall_index"]
    features = [f for f in possible_features if f in df.columns]
    # Fill missing values in features with 0
    df[features] = df[features].fillna(0)
    df = df[features + ["label"]]
    return df

def plot_feature_importance(model, feature_names):
    # Disabled plotting of feature importance as per user request
    pass

def train():
    print("Loading processed rockfall data...")
    df = load_data()
    print(f"Data shape: {df.shape}")
    print(df.head())

    X = df[["ground_displacement", "precipitation", "temperature", "rockfall_index"]]
    y = df["label"]

    # Handle class imbalance with SMOTE
    smote = SMOTE(random_state=42)
    X_resampled, y_resampled = smote.fit_resample(X, y)
    print(f"After SMOTE resampling, dataset shape: {X_resampled.shape}")

    random_state = random.randint(0, 10000)
    print(f"Using random_state={random_state} for train_test_split")
    X_train, X_test, y_train, y_test = train_test_split(X_resampled, y_resampled, test_size=0.2, random_state=random_state)

    models = {
        "XGBoost": XGBClassifier(use_label_encoder=False, eval_metric="logloss", random_state=random_state),
        "RandomForest": RandomForestClassifier(random_state=random_state),
        "LogisticRegression": LogisticRegression(max_iter=1000, random_state=random_state)
    }

    best_model = None
    best_auc = 0

    # Hyperparameter grids for tuning
    param_grids = {
        "XGBoost": {
            'n_estimators': [50, 100],
            'max_depth': [3, 5],
            'learning_rate': [0.1, 0.01]
        },
        "RandomForest": {
            'n_estimators': [50, 100],
            'max_depth': [None, 10, 20]
        },
        "LogisticRegression": {
            'C': [0.1, 1, 10],
            'solver': ['lbfgs']
        }
    }

    # Cross-validation setup
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=random_state)

    for name, model in models.items():
        print(f"Hyperparameter tuning for {name}...")
        grid_search = GridSearchCV(model, param_grids[name], cv=cv, scoring='roc_auc', n_jobs=-1)
        grid_search.fit(X_resampled, y_resampled)
        best_estimator = grid_search.best_estimator_
        print(f"Best params for {name}: {grid_search.best_params_}")

        # Evaluate with cross-validation
        cv_scores = cross_val_score(best_estimator, X_resampled, y_resampled, cv=cv, scoring='roc_auc')
        print(f"{name} CV AUC scores: {cv_scores}")
        print(f"{name} CV AUC mean: {cv_scores.mean():.4f}")

        # Train on train split and evaluate on test split
        best_estimator.fit(X_train, y_train)
        y_prob = best_estimator.predict_proba(X_test)[:, 1]
        y_pred = best_estimator.predict(X_test)
        auc = roc_auc_score(y_test, y_prob)
        acc = accuracy_score(y_test, y_pred)
        f1 = f1_score(y_test, y_pred)
        mcc = matthews_corrcoef(y_test, y_pred)
        print(f"{name} Test AUC: {auc:.4f}, Accuracy: {acc:.4f}, F1: {f1:.4f}, MCC: {mcc:.4f}")
        print(classification_report(y_test, y_pred))
        print("Confusion Matrix:")
        print(confusion_matrix(y_test, y_pred))



        if auc > best_auc:
            best_auc = auc
            best_model = best_estimator

    joblib.dump(best_model, MODEL_OUT)
    print(f"Saved best model ({best_model.__class__.__name__}) to {MODEL_OUT}")
    print(f"Best AUC: {best_auc:.4f}")

    # Save best model metrics to CSV
    metrics_df = pd.DataFrame([{
        "model": best_model.__class__.__name__,
        "auc": best_auc,
        "accuracy": acc,
        "f1": f1,
        "mcc": mcc
    }])
    metrics_path = OUT / "model_metrics.csv"
    metrics_df.to_csv(metrics_path, index=False)
    print(f"Saved model metrics to {metrics_path}")

if __name__ == "__main__":
    train()
