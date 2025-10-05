import numpy as np
import pandas as pd
from pathlib import Path
import json

DATA_DIR = Path(__file__).parent.parent.parent / "data"

def generate_synthetic_data(n=2000, seed=42):
    """
    Generate synthetic sensor data for rockfall prediction.
    """
    rng = np.random.RandomState(seed)
    displacement = rng.normal(0.5, 0.2, n)
    pore_pressure = rng.normal(100, 20, n)
    strain = rng.normal(0.01, 0.005, n)
    vibration = rng.normal(0.1, 0.05, n)  # Synthetic vibration data
    acoustic = rng.exponential(0.5, n)  # Synthetic acoustic sensor data
    rainfall = rng.exponential(5, n)
    temperature = rng.normal(25, 5, n)
    label = (displacement > 0.8) | (pore_pressure > 140) | ((rainfall > 10) & (strain > 0.015))
    df = pd.DataFrame({
        "displacement": displacement,
        "pore_pressure": pore_pressure,
        "strain": strain,
        "vibration": vibration,
        "acoustic": acoustic,
        "rainfall": rainfall,
        "temperature": temperature,
        "label": label.astype(int)
    })
    return df

def generate_varied_synthetic_data(n=2000, high_risk_factor=1.5):
    """
    Generate synthetic data with varied risk factors for more diverse training.
    """
    rng = np.random.RandomState(42)
    displacement = rng.normal(0.5 * high_risk_factor, 0.2, n)
    pore_pressure = rng.normal(100 * high_risk_factor, 20, n)
    strain = rng.normal(0.01 * high_risk_factor, 0.005, n)
    vibration = rng.normal(0.1 * high_risk_factor, 0.05, n)  # Synthetic vibration data
    acoustic = rng.exponential(0.5 * high_risk_factor, n)  # Synthetic acoustic sensor data
    rainfall = rng.exponential(5 * high_risk_factor, n)
    temperature = rng.normal(25, 5, n)
    label = (displacement > 0.8) | (pore_pressure > 140) | ((rainfall > 10) & (strain > 0.015))
    df = pd.DataFrame({
        "displacement": displacement,
        "pore_pressure": pore_pressure,
        "strain": strain,
        "vibration": vibration,
        "acoustic": acoustic,
        "rainfall": rainfall,
        "temperature": temperature,
        "label": label.astype(int)
    })
    return df

def load_csv_data(filepath):
    """
    Load sensor data from a CSV file.
    Expected columns: displacement, pore_pressure, strain, vibration, acoustic, rainfall, temperature, label (optional)
    """
    if not Path(filepath).exists():
        raise FileNotFoundError(f"CSV file not found: {filepath}")
    df = pd.read_csv(filepath)
    return df

def load_geojson_data(filepath):
    """
    Load data from a GeoJSON file. Placeholder for geospatial sensor data.
    Assumes features have properties with sensor data.
    """
    if not Path(filepath).exists():
        raise FileNotFoundError(f"GeoJSON file not found: {filepath}")
    with open(filepath, 'r') as f:
        data = json.load(f)
    features = data.get('features', [])
    records = []
    for feature in features:
        props = feature.get('properties', {})
        records.append(props)
    df = pd.DataFrame(records)
    return df

if __name__ == "__main__":
    df = generate_synthetic_data(100)
    print(df.head())
    # Example usage:
    # df_csv = load_csv_data(DATA_DIR / "sensor_data.csv")
    # df_geo = load_geojson_data(DATA_DIR / "sample_risk.geojson")
