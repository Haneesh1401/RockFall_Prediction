import sys
from pathlib import Path

# Add the project root to the Python path
project_root = Path(__file__).parent.parent.parent.resolve()
sys.path.insert(0, str(project_root))

# Import after modifying sys.path
import importlib
import os

# Adjust sys.path to include the absolute path to the data directory
data_dir_path = os.path.abspath(os.path.join(project_root, "data"))
if data_dir_path not in sys.path:
    sys.path.insert(0, data_dir_path)

download_data = importlib.import_module("download_data")
ml_data_loader = importlib.import_module("backend.app.ml.data_loader")
ml_preprocess = importlib.import_module("backend.app.ml.preprocess")

download_rockfall_dataset = download_data.download_rockfall_dataset
load_csv_data = ml_data_loader.load_csv_data
load_geojson_data = ml_data_loader.load_geojson_data
preprocess_sensor_data = ml_preprocess.preprocess_sensor_data

# Fix import for download_data module by using relative import
import importlib.util
import os

spec = importlib.util.spec_from_file_location("download_data", os.path.join(project_root, "data", "download_data.py"))
download_data = importlib.util.module_from_spec(spec)

def fetch_and_process_data():
    # Step 1: Download the dataset
    success = download_rockfall_dataset()
    if not success:
        print("Failed to download dataset. Exiting.")
        return None

    # Step 2: Define data directory and files
    data_dir = Path(__file__).parent.parent.parent / "data" / "raw"
    csv_file = data_dir / "rockfall_dataset.csv"  # Assuming CSV file name after extraction
    geojson_file = data_dir / "sample_risk.geojson"  # Example geojson file

    # Step 3: Load data
    df = None
    if csv_file.exists():
        print(f"Loading CSV data from {csv_file}")
        df = load_csv_data(csv_file)
    elif geojson_file.exists():
        print(f"Loading GeoJSON data from {geojson_file}")
        df = load_geojson_data(geojson_file)
    else:
        print("No suitable data file found to load.")
        return None

    # Step 4: Preprocess data
    processed_df = preprocess_sensor_data(df)
    print("Data fetched and processed successfully.")
    return processed_df

if __name__ == "__main__":
    df = fetch_and_process_data()
    if df is not None:
        print(df.head())
