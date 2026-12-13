"""Carbohydrate lookup: turn a food name and a portion weight into grams of carbs."""

import csv
from dataclasses import dataclass
from pathlib import Path

from carb_model.config import NUTRITION_TABLE_PATH


@dataclass(frozen=True)
class CarbRange:
    """Carbohydrate content in grams per 100 g of food, as a (min, max) range."""

    min_g_per_100g: float
    max_g_per_100g: float
    verified: bool = False


def load_carb_table(path: Path = NUTRITION_TABLE_PATH) -> dict[str, CarbRange]:
    """Read the CSV and return only the foods that have values filled in."""
    table: dict[str, CarbRange] = {}
    with path.open(newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            low = row["carbs_g_per_100g_min"].strip()
            high = row["carbs_g_per_100g_max"].strip()
            if low and high:
                verified_raw = (row.get("verified") or "").strip().lower()
                table[row["class_name"]] = CarbRange(
                    min_g_per_100g=float(low),
                    max_g_per_100g=float(high),
                    verified=(verified_raw == "true"),
                )
    return table


def estimate_carbs(
    carb_range: CarbRange, grams_min: float, grams_max: float
) -> tuple[float, float]:
    """Return the (min, max) carbs in grams for a portion between the given weights."""
    if grams_min < 0 or grams_max < grams_min:
        raise ValueError("Portion weights must satisfy 0 <= grams_min <= grams_max.")
    return (
        grams_min * carb_range.min_g_per_100g / 100,
        grams_max * carb_range.max_g_per_100g / 100,
    )
