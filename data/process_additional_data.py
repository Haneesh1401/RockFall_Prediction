import pandas as pd
import os
from pathlib import Path

def process_additional_rockfall_data():
    """
    Process the additional rockfall dataset extracted from rockfall_dataset.zip
    """
    raw_dir = Path(__file__).parent / "raw" / "rockfall_dataset" / "Zenodo_dataset_R2" / "Figs. 3-4-S1"

    # Load rockfall incident data
    rci_file = raw_dir / "Rockfall_Tasch_RCI_r.txt"
    if rci_file.exists():
        # The file has tab-separated values but read_table might not work due to quotes
        with open(rci_file, 'r') as f:
            lines = f.readlines()
        # Parse the data lines (skip header if any)
        data_lines = [line.strip() for line in lines if line.strip() and not line.startswith('"yr')]
        # Split by tabs
        parsed_data = []
        for line in data_lines:
            parts = line.split()
            if len(parts) >= 16:  # Expected number of columns
                parsed_data.append(parts[:16])  # Take first 16 columns
        rci_df = pd.DataFrame(parsed_data, columns=[
            "yr", "cumulated_DBH", "GD", "Sample_depth", "NAtrees", "Tcovered", "TNotcovered",
            "Slopwdth_wo_tcovered", "RCI", "corrected_nno_impact_t", "event_range_covered",
            "Rockfallevent_missed", "RCI_std", "GD_std", "Rock_smoothed", "extra"
        ])
        # Convert to numeric, drop extra
        for col in rci_df.columns[:-1]:
            rci_df[col] = pd.to_numeric(rci_df[col], errors='coerce')
        rci_df.drop("extra", axis=1, inplace=True)
        print(f"Loaded RCI data: {rci_df.shape}")
    else:
        print("RCI file not found")
        return None

    # Load precipitation data
    prc_file = raw_dir / "Imfeld23_prc.txt"
    if prc_file.exists():
        prc_df = pd.read_table(prc_file, sep="\t", header=None, names=["date", "precipitation"])
        prc_df["precipitation"] = pd.to_numeric(prc_df["precipitation"], errors='coerce')
        prc_df["year"] = pd.to_datetime(prc_df["date"], errors='coerce').dt.year
        prc_df = prc_df[["year", "precipitation"]].dropna()
        # Aggregate by year (sum precipitation per year)
        prc_df = prc_df.groupby("year", as_index=False).sum()
        print(f"Loaded precipitation data: {prc_df.shape}")
    else:
        print("Precipitation file not found")
        prc_df = None

    # Load temperature data
    tmp_file = raw_dir / "Imfeld23_tmp.txt"
    if tmp_file.exists():
        tmp_df = pd.read_table(tmp_file, sep="\t", header=None, names=["date", "temperature"])
        tmp_df["temperature"] = pd.to_numeric(tmp_df["temperature"], errors='coerce')
        tmp_df["year"] = pd.to_datetime(tmp_df["date"], errors='coerce').dt.year
        tmp_df = tmp_df[["year", "temperature"]].dropna()
        # Aggregate by year (mean temperature per year)
        tmp_df = tmp_df.groupby("year", as_index=False).mean()
        print(f"Loaded temperature data: {tmp_df.shape}")
    else:
        print("Temperature file not found")
        tmp_df = None

    # Merge data on year
    df = rci_df.copy()
    df["yr"] = df["yr"].fillna(0).astype(int)  # Fill NaN with 0 and convert to int for merging
    if prc_df is not None:
        prc_df["year"] = prc_df["year"].fillna(0).astype(int)
        df = df.merge(prc_df, left_on="yr", right_on="year", how="left")
        df.drop("year", axis=1, inplace=True)
    if tmp_df is not None:
        tmp_df["year"] = tmp_df["year"].fillna(0).astype(int)
        df = df.merge(tmp_df, left_on="yr", right_on="year", how="left")
        df.drop("year", axis=1, inplace=True)

    # Rename columns for clarity
    df.rename(columns={
        "yr": "year",
        "cumulated_DBH": "cumulated_dbh",
        "GD": "ground_displacement",
        "Sample_depth": "sample_depth",
        "NAtrees": "na_trees",
        "Tcovered": "trees_covered",
        "TNotcovered": "trees_not_covered",
        "Slopwdth_wo_tcovered": "slope_width_without_trees",
        "RCI": "rockfall_index",
        "corrected_nno_impact_t": "corrected_no_impact_trees",
        "event_range_covered": "event_range_covered",
        "Rockfallevent_missed": "rockfall_events_missed",
        "RCI_std": "rockfall_index_std",
        "GD_std": "ground_displacement_std",
        "Rock_smoothed": "rockfall_smoothed"
    }, inplace=True)

    # Create label based on rockfall index (high risk if RCI > threshold)
    df["label"] = (df["rockfall_index"] > df["rockfall_index"].quantile(0.8)).astype(int)

    # Save to CSV
    output_file = Path(__file__).parent / "processed_additional_rockfall_data.csv"
    df.to_csv(output_file, index=False)
    print(f"Saved processed additional data to {output_file}")
    print(f"Final dataset shape: {df.shape}")
    print(f"Columns: {list(df.columns)}")

    return df

if __name__ == "__main__":
    process_additional_rockfall_data()
