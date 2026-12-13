"""Tests for the carbohydrate lookup and side accompaniments."""

import pytest

from carb_model.nutrition.sides import calculate_sides_carbs
from carb_model.nutrition.table import CarbRange, estimate_carbs, load_carb_table
from carb_model.portion import load_portion_table
from carb_model.recognition.classes import BASE_CLASSES


def test_estimate_carbs_pairs_min_with_min_and_max_with_max():
    carbs = estimate_carbs(CarbRange(20.0, 30.0), grams_min=100, grams_max=200)
    assert carbs == (20.0, 60.0)


def test_estimate_carbs_rejects_inverted_portion_range():
    with pytest.raises(ValueError):
        estimate_carbs(CarbRange(20.0, 30.0), grams_min=200, grams_max=100)


def test_load_carb_table_skips_rows_without_values(tmp_path):
    csv_file = tmp_path / "table.csv"
    csv_file.write_text(
        "class_name,carbs_g_per_100g_min,carbs_g_per_100g_max,source\n"
        "fried_rice,27.62,32.5,USDA\n"
        "pizza,,,\n",
        encoding="utf-8",
    )
    assert load_carb_table(csv_file) == {"fried_rice": CarbRange(27.62, 32.5)}


def test_full_nutrition_and_portion_tables_in_sync():
    carbs = load_carb_table()
    portions = load_portion_table()
    assert len(carbs) == 143
    assert set(carbs) == set(portions)
    assert all(c in carbs for c in BASE_CLASSES)
    assert "maklube" in carbs and "kunafa" in carbs
    assert carbs["fried_rice"].verified is True
    assert all(v.verified for v in carbs.values())


def test_calculate_sides_carbs_and_unknown_side():
    total_g, c_min, c_max, details = calculate_sides_carbs(["pita_bread", "ayran_yogurt"])
    assert total_g == 260.0
    assert c_min == 35.0
    assert c_max == 42.6
    assert len(details) == 2

    with pytest.raises(ValueError):
        calculate_sides_carbs(["unknown_bread"])
