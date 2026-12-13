"""Inspect TurkishFoods-25 and save a few pilav images for a visual check."""

import io

import pandas as pd
from PIL import Image

from carb_model.config import DATA_DIR

PARQUET_DIR = DATA_DIR / "turkishfoods25"
SAMPLES_DIR = DATA_DIR / "samples_pilav"
PILAV_LABEL = 21  # "Pirinç Pilavı" in the dataset card's label table
NUM_SAMPLES = 12


def main() -> None:
    train = pd.read_parquet(PARQUET_DIR / "train-00000-of-00001.parquet")
    print(f"columns: {train.columns.tolist()}")
    print(f"images: {len(train)}")
    print(f"pilav images: {(train['label'] == PILAV_LABEL).sum()}")

    SAMPLES_DIR.mkdir(exist_ok=True)
    pilav = train[train["label"] == PILAV_LABEL].head(NUM_SAMPLES)
    for index, row in enumerate(pilav.itertuples()):
        image = Image.open(io.BytesIO(row.image["bytes"]))
        image.convert("RGB").save(SAMPLES_DIR / f"pilav_{index:02d}.jpg")
    print(f"saved {len(pilav)} samples to {SAMPLES_DIR}")


if __name__ == "__main__":
    main()