import os
import requests
import zipfile

# Path where you want to save data
folder = r"C:\\Users\\Haneesh.B\\Downloads\\ROCKFALL-PREDICTOR\\data\\raw"
os.makedirs(folder, exist_ok=True)

url = "https://zenodo.org/records/10142460/files/Zenodo_dataset_R2.zip?download=1"
file_path = os.path.join(folder, "rockfall_dataset.zip")

def extract_zip(zip_path, extract_to):
    if not os.path.exists(extract_to):
        print(f"Extracting {zip_path}...")
        with zipfile.ZipFile(zip_path, "r") as zip_ref:
            zip_ref.extractall(extract_to)
        print(f"Extracted to: {extract_to}")
    else:
        print(f"Extraction folder already exists: {extract_to}")

print("Downloading dataset...")
response = requests.get(url, stream=True)
if response.status_code == 200:
    with open(file_path, "wb") as f:
        for chunk in response.iter_content(chunk_size=8192):
            if chunk:
                f.write(chunk)
    print(f"  Downloaded: {file_path}")

    # Unzip Zenodo dataset
    zenodo_extract_folder = os.path.join(folder, "Zenodo_dataset_R2")
    extract_zip(file_path, folder)

    # Unzip rockfall_dataset.zip if present
    rockfall_zip_path = os.path.join(folder, "rockfall_dataset.zip")
    rockfall_extract_folder = os.path.join(folder, "rockfall_dataset")
    if os.path.exists(rockfall_zip_path):
        extract_zip(rockfall_zip_path, rockfall_extract_folder)
else:
    print(f"  Failed to download. Status code: {response.status_code}")
