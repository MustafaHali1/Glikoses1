"""Tests for the 3D portion estimation module."""

from pathlib import Path

import numpy as np
from PIL import Image

from carb_model.portion import (
    PortionRange,
    convert_portion_to_cooked,
    estimate_portion,
    estimate_volume_cm3,
    load_portion_table,
)
from carb_model.portion.estimate import scale_portion_by_fill
from carb_model.recognition.data_combined import ALL_CLASSES


def test_portion_table_covers_all_combined_classes():
    table = load_portion_table()
    missing = [c for c in ALL_CLASSES if c not in table]
    assert missing == []
    assert table["pirinc_pilavi"].density_g_per_cm3 > 0


def test_scale_portion_by_fill_labels_and_bounds():
    base = PortionRange(100.0, 200.0)
    low_min, low_max, low_label = scale_portion_by_fill(base, 0.20)
    med_min, med_max, med_label = scale_portion_by_fill(base, 0.45)
    high_min, high_max, high_label = scale_portion_by_fill(base, 0.70)

    assert low_label == "small"
    assert med_label == "medium"
    assert high_label == "large"
    assert low_min < med_min < high_min
    assert low_max < med_max < high_max


def test_estimate_portion_without_image_uses_food_baseline():
    est = estimate_portion("baklava")
    assert est.method == "food_baseline"
    assert est.fill_ratio is None
    assert est.volume_cm3 is None
    assert (est.min_g, est.max_g) == (70.0, 130.0)
    assert est.estimated_g == 100.0


def test_estimate_volume_and_portion_with_image(tmp_path: Path):
    img_path = tmp_path / "sample.jpg"
    arr = np.full((128, 128, 3), 240, dtype=np.uint8)
    arr[32:96, 32:96] = [180, 90, 40]
    Image.fromarray(arr).save(img_path)

    vol_small_plate = estimate_volume_cm3(img_path, plate_diameter_cm=20.0)
    vol_large_plate = estimate_volume_cm3(img_path, plate_diameter_cm=30.0)
    assert vol_large_plate.volume_cm3 > vol_small_plate.volume_cm3

    est = estimate_portion("pirinc_pilavi", image_path=img_path, plate_diameter_cm=26.0)
    assert est.method == "heuristic_plate_estimate"
    assert est.volume_cm3 is not None and est.volume_cm3 > 0
    assert est.estimated_g > 0
    assert est.min_g <= est.estimated_g <= est.max_g


def test_convert_portion_to_cooked_raw_vs_cooked():
    cooked_same, f1 = convert_portion_to_cooked("pirinc_pilavi", 200.0, weight_state="cooked")
    assert (cooked_same, f1) == (200.0, 1.0)

    cooked_rice, f2 = convert_portion_to_cooked("pirinc_pilavi", 100.0, weight_state="raw")
    assert (cooked_rice, f2) == (250.0, 2.5)

    cooked_meat, f3 = convert_portion_to_cooked("kebap", 200.0, weight_state="raw")
    assert (cooked_meat, f3) == (150.0, 0.75)
