import pandas as pd
import numpy as np
from shapely.geometry import shape, Point
import rasterio
from rasterio.features import geometry_mask

def preprocess_sensor_data(df):
    """
    Preprocess sensor data for rockfall prediction.
    - Handle missing values
    - Normalization
    - Feature engineering
    - Geospatial feature extraction (if lat/lon present)
    """
    # Fill missing values with median
    df = df.fillna(df.median())

    # Normalization (z-score)
    numeric_cols = ['displacement', 'pore_pressure', 'strain', 'rainfall', 'temperature']
    for col in numeric_cols:
        if col in df.columns:
            df[f'{col}_normalized'] = (df[col] - df[col].mean()) / df[col].std()

    # Feature engineering: interaction terms
    df['displacement_strain_interaction'] = df['displacement'] * df['strain']
    df['rainfall_temperature_interaction'] = df['rainfall'] * df['temperature']
    df['pore_pressure_rainfall_ratio'] = df['pore_pressure'] / (df['rainfall'] + 1)  # Avoid division by zero

    # Geospatial feature extraction placeholder
    if 'lat' in df.columns and 'lon' in df.columns:
        # For example, add a feature indicating if point is within a hazard zone
        # This requires a hazard zone raster or polygon mask (not provided here)
        df['in_hazard_zone'] = False  # Placeholder, implement as needed

    return df

if __name__ == "__main__":
    # Example usage
    sample_data = {
        "displacement": [0.5, 0.9, np.nan],
        "pore_pressure": [100, 150, 110],
        "strain": [0.01, 0.02, 0.015],
        "rainfall": [5, 12, 7],
        "temperature": [25, 30, 22],
        "lat": [45.0, 45.1, 45.2],
        "lon": [7.0, 7.1, 7.2]
    }
    df = pd.DataFrame(sample_data)
    processed_df = preprocess_sensor_data(df)
    print(processed_df)
