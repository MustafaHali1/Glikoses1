"""Create an empty carbohydrate table with one row per Food-101 class."""

import csv

from carb_model.config import NUTRITION_TABLE_PATH
from carb_model.recognition.predict import load_class_names

COLUMNS = ["class_name", "carbs_g_per_100g_min", "carbs_g_per_100g_max", "source"]


def main() -> None:
    if NUTRITION_TABLE_PATH.exists():
        raise SystemExit(f"{NUTRITION_TABLE_PATH} already exists, not overwriting.")

    with NUTRITION_TABLE_PATH.open("w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(COLUMNS)
        for name in load_class_names():
            writer.writerow([name, "", "", ""])
    print(f"created {NUTRITION_TABLE_PATH}")


if __name__ == "__main__":
    main()