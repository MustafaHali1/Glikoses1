"""Tests for multi-food region detection and multi-dish aggregation."""

from pathlib import Path

import numpy as np
from PIL import Image

from carb_model.pipeline import analyze_image
from carb_model.recognition.multi_food import DetectedFoodItem, detect_food_regions


def test_uniform_plate_stays_single_region(tmp_path: Path):
    img_path = tmp_path / "uniform.jpg"
    arr = np.full((128, 128, 3), 240, dtype=np.uint8)
    arr[24:104, 24:104] = [180, 90, 40]
    Image.fromarray(arr).save(img_path)

    regions = detect_food_regions(img_path)
    assert len(regions) == 1
    assert regions[0].area_share == 1.0


def test_two_distinct_foods_split_into_multiple_regions(tmp_path: Path):
    img_path = tmp_path / "mixed.jpg"
    arr = np.full((128, 128, 3), 245, dtype=np.uint8)
    # Left half: golden pilav; right half: dark red stew
    arr[24:104, 24:64] = [220, 180, 70]
    arr[24:104, 64:104] = [140, 35, 25]
    Image.fromarray(arr).save(img_path)

    regions = detect_food_regions(img_path)
    assert len(regions) >= 2
    assert abs(sum(r.area_share for r in regions) - 1.0) < 0.05


def test_analyze_image_multi_food_sums_items(tmp_path: Path, monkeypatch):
    img_path = tmp_path / "plate.jpg"
    arr = np.full((128, 128, 3), 245, dtype=np.uint8)
    arr[24:104, 24:104] = [200, 150, 90]
    Image.fromarray(arr).save(img_path)

    fake_items = [
        DetectedFoodItem("pirinc_pilavi", 0.85, 0.6, (24, 24, 64, 104)),
        DetectedFoodItem("kuru_fasulye", 0.78, 0.4, (64, 24, 104, 104)),
    ]
    monkeypatch.setattr(
        "carb_model.pipeline.predict_multi_food", lambda path: fake_items
    )

    res = analyze_image(img_path, multi_food=True)
    assert res["mode"] == "multi_food"
    assert len(res["items"]) == 2
    expected_est = round(sum(i["estimated_g"] for i in res["items"]), 1)
    assert res["estimated_g"] == expected_est
    assert res["carbs_g"] is not None and res["carbs_g"][1] > res["carbs_g"][0]
