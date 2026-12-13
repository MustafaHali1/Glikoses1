"""Portion weight estimation: 3D volume × food density + serving bounds."""

from __future__ import annotations

import csv
from dataclasses import dataclass
from pathlib import Path

from carb_model.config import DEFAULT_PORTION_GRAMS, PORTION_TABLE_PATH
from carb_model.portion.depth import (
    DEFAULT_PLATE_DIAMETER_CM,
    estimate_volume_cm3,
)

DEFAULT_DENSITY_G_PER_CM3 = 0.90
DEFAULT_TYPICAL_HEIGHT_CM = 3.2


@dataclass(frozen=True)
class PortionRange:
    """Typical serving parameters for a food class."""

    min_g: float
    max_g: float
    density_g_per_cm3: float = DEFAULT_DENSITY_G_PER_CM3
    typical_height_cm: float = DEFAULT_TYPICAL_HEIGHT_CM
    raw_to_cooked_factor: float = 1.0


@dataclass(frozen=True)
class PortionEstimate:
    """Estimated portion weight (grams) and 3D geometry metadata."""

    min_g: float
    max_g: float
    estimated_g: float
    size_label: str
    fill_ratio: float | None
    volume_cm3: float | None
    density_g_per_cm3: float
    plate_diameter_cm: float | None
    method: str


def load_portion_table(path: Path = PORTION_TABLE_PATH) -> dict[str, PortionRange]:
    """Read per-food serving bounds, density, and typical height from CSV."""
    table: dict[str, PortionRange] = {}
    with path.open(newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            low = row["portion_g_min"].strip()
            high = row["portion_g_max"].strip()
            if not (low and high):
                continue
            density = float(row.get("density_g_per_cm3") or DEFAULT_DENSITY_G_PER_CM3)
            height = float(row.get("typical_height_cm") or DEFAULT_TYPICAL_HEIGHT_CM)
            factor = float(row.get("raw_to_cooked_factor") or 1.0)
            table[row["class_name"]] = PortionRange(
                min_g=float(low),
                max_g=float(high),
                density_g_per_cm3=density,
                typical_height_cm=height,
                raw_to_cooked_factor=factor,
            )
    return table


def scale_portion_by_fill(
    base: PortionRange, fill_ratio: float
) -> tuple[float, float, str]:
    """Scale a food's standard serving range based on 2D visual food coverage."""
    clamped = max(0.15, min(0.75, fill_ratio))
    scale = 0.75 + (clamped - 0.15) / (0.75 - 0.15) * (1.30 - 0.75)

    if fill_ratio < 0.30:
        label = "small"
    elif fill_ratio <= 0.58:
        label = "medium"
    else:
        label = "large"

    return (round(base.min_g * scale, 1), round(base.max_g * scale, 1), label)


def convert_portion_to_cooked(
    food: str,
    portion_g: float,
    weight_state: str = "cooked",
    portion_table: dict[str, PortionRange] | None = None,
) -> tuple[float, float]:
    """Convert a user-provided weight ('raw' or 'cooked') into cooked-equivalent grams.

    Returns (cooked_grams, factor_applied).
    """
    if portion_g < 0:
        raise ValueError("portion_g must be non-negative.")
    state = weight_state.strip().lower()
    if state == "cooked":
        return (round(float(portion_g), 1), 1.0)
    if state != "raw":
        raise ValueError("weight_state must be 'cooked' or 'raw'.")

    table = portion_table if portion_table is not None else load_portion_table()
    base = table.get(food)
    factor = base.raw_to_cooked_factor if base is not None else 1.0
    return (round(float(portion_g) * factor, 1), factor)


def _size_label_for_weight(weight_g: float, base: PortionRange) -> str:
    if weight_g < base.min_g * 0.95:
        return "small"
    if weight_g > base.max_g * 1.05:
        return "large"
    return "medium"


def estimate_portion(
    food: str,
    image_path: Path | None = None,
    plate_diameter_cm: float = DEFAULT_PLATE_DIAMETER_CM,
    portion_table: dict[str, PortionRange] | None = None,
) -> PortionEstimate:
    """Estimate portion weight (grams) via 3D volume × density when image is given."""
    table = portion_table if portion_table is not None else load_portion_table()
    base = table.get(food) or PortionRange(*DEFAULT_PORTION_GRAMS)

    if image_path is not None:
        vol = estimate_volume_cm3(
            image_path,
            plate_diameter_cm=plate_diameter_cm,
            typical_peak_height_cm=base.typical_height_cm,
        )
        raw_weight_g = vol.volume_cm3 * base.density_g_per_cm3
        # Guard against close-up/extreme camera angles by clamping and blending
        # the heuristic visual estimate (35%) with the food's standard midpoint (65%).
        lower_bound = base.min_g * 0.70
        upper_bound = base.max_g * 1.25
        clamped_raw_g = max(lower_bound, min(upper_bound, raw_weight_g))
        midpoint = (base.min_g + base.max_g) / 2.0
        estimated_g = round(0.65 * midpoint + 0.35 * clamped_raw_g, 1)

        min_g = round(estimated_g * 0.85, 1)
        max_g = round(estimated_g * 1.15, 1)
        size_label = _size_label_for_weight(estimated_g, base)

        return PortionEstimate(
            min_g=min_g,
            max_g=max_g,
            estimated_g=estimated_g,
            size_label=size_label,
            fill_ratio=vol.fill_ratio,
            volume_cm3=vol.volume_cm3,
            density_g_per_cm3=base.density_g_per_cm3,
            plate_diameter_cm=vol.plate_diameter_cm,
            method="heuristic_plate_estimate",
        )

    midpoint = round((base.min_g + base.max_g) / 2.0, 1)
    return PortionEstimate(
        min_g=round(base.min_g, 1),
        max_g=round(base.max_g, 1),
        estimated_g=midpoint,
        size_label="medium",
        fill_ratio=None,
        volume_cm3=None,
        density_g_per_cm3=base.density_g_per_cm3,
        plate_diameter_cm=None,
        method="food_baseline",
    )
