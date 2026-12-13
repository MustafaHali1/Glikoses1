"""End-to-end pipeline: image -> food class(es) -> 3D portion + sides -> carbs."""

from pathlib import Path

from carb_model.nutrition.sides import calculate_sides_carbs
from carb_model.nutrition.table import estimate_carbs, load_carb_table
from carb_model.portion import (
    DEFAULT_PLATE_DIAMETER_CM,
    convert_portion_to_cooked,
    estimate_portion,
)
from carb_model.recognition.multi_food import predict_multi_food
from carb_model.recognition.predict import predict_image


def _apply_sides(result: dict, sides: list[str] | None) -> dict:
    """Add optional bread/side accompaniments to a pipeline result dict."""
    if not sides:
        return result

    sides_g, sides_c_min, sides_c_max, details = calculate_sides_carbs(sides)
    result["sides"] = details
    result["sides_g"] = sides_g
    result["estimated_g"] = round(result["estimated_g"] + sides_g, 1)
    p_min, p_max = result["portion_g"]
    result["portion_g"] = [round(p_min + sides_g, 1), round(p_max + sides_g, 1)]
    if result["carbs_g"] is not None:
        c_min, c_max = result["carbs_g"]
        result["carbs_g"] = [
            round(c_min + sides_c_min, 1),
            round(c_max + sides_c_max, 1),
        ]
    else:
        result["carbs_g"] = [sides_c_min, sides_c_max]
    return result


def _analyze_multi_food(
    image_path: Path,
    plate_cm: float = DEFAULT_PLATE_DIAMETER_CM,
) -> dict:
    """Analyze a plate that may contain multiple distinct dishes."""
    detected = predict_multi_food(image_path)
    carb_table = load_carb_table()

    items: list[dict] = []
    total_estimated_g = 0.0
    total_min_g = 0.0
    total_max_g = 0.0
    total_carbs_min = 0.0
    total_carbs_max = 0.0
    has_carbs = False
    all_verified = True

    for det in detected:
        portion = estimate_portion(
            det.food, image_path=image_path, plate_diameter_cm=plate_cm
        )
        item_est_g = round(portion.estimated_g * det.area_share, 1)
        item_min_g = round(portion.min_g * det.area_share, 1)
        item_max_g = round(portion.max_g * det.area_share, 1)

        total_estimated_g += item_est_g
        total_min_g += item_min_g
        total_max_g += item_max_g

        item_carbs = None
        carb_range = carb_table.get(det.food)
        item_verified = False
        if carb_range is not None:
            c_low, c_high = estimate_carbs(carb_range, item_min_g, item_max_g)
            item_carbs = [round(c_low, 1), round(c_high, 1)]
            total_carbs_min += c_low
            total_carbs_max += c_high
            has_carbs = True
            item_verified = carb_range.verified
        if not item_verified:
            all_verified = False

        items.append(
            {
                "food": det.food,
                "confidence": round(det.confidence, 3),
                "area_share": det.area_share,
                "estimated_g": item_est_g,
                "portion_g": [item_min_g, item_max_g],
                "carbs_g": item_carbs,
                "carbs_verified": item_verified,
            }
        )

    primary = items[0]
    return {
        "mode": "multi_food",
        "food": primary["food"],
        "confidence": primary["confidence"],
        "estimated_g": round(total_estimated_g, 1),
        "portion_g": [round(total_min_g, 1), round(total_max_g, 1)],
        "portion_is_assumed": True,
        "portion_method": "heuristic_plate_estimate_multi",
        "carbs_g": (
            [round(total_carbs_min, 1), round(total_carbs_max, 1)]
            if has_carbs
            else None
        ),
        "carbs_verified": has_carbs and all_verified,
        "items": items,
    }


def analyze_image(
    image_path: Path,
    portion_g: float | None = None,
    plate_cm: float = DEFAULT_PLATE_DIAMETER_CM,
    multi_food: bool = False,
    sides: list[str] | None = None,
    weight_state: str = "cooked",
) -> dict:
    """Analyze one food photo and return a JSON-serializable result."""
    if multi_food and portion_g is None:
        return _apply_sides(_analyze_multi_food(image_path, plate_cm=plate_cm), sides)

    predictions = predict_image(image_path)
    food, confidence = predictions[0]

    input_portion_g = None
    raw_to_cooked_factor = None
    if portion_g is not None:
        input_portion_g = round(float(portion_g), 1)
        cooked_g, factor = convert_portion_to_cooked(
            food, portion_g, weight_state=weight_state
        )
        portion_min = portion_max = estimated_g = cooked_g
        portion_is_assumed = False
        portion_size = None
        portion_fill_ratio = None
        volume_cm3 = None
        density_g_per_cm3 = None
        raw_to_cooked_factor = factor
        portion_method = (
            "user_provided_raw_converted"
            if weight_state.strip().lower() == "raw"
            else "user_provided_cooked"
        )
    else:
        portion = estimate_portion(
            food, image_path=image_path, plate_diameter_cm=plate_cm
        )
        portion_min, portion_max = portion.min_g, portion.max_g
        estimated_g = portion.estimated_g
        portion_is_assumed = True
        portion_size = portion.size_label
        portion_fill_ratio = portion.fill_ratio
        volume_cm3 = portion.volume_cm3
        density_g_per_cm3 = portion.density_g_per_cm3
        portion_method = portion.method

    carb_range = load_carb_table().get(food)
    carbs_g = None
    carbs_verified = False
    if carb_range is not None:
        low, high = estimate_carbs(carb_range, portion_min, portion_max)
        carbs_g = [round(low, 1), round(high, 1)]
        carbs_verified = carb_range.verified

    result = {
        "food": food,
        "confidence": round(confidence, 3),
        "estimated_g": estimated_g,
        "portion_g": [portion_min, portion_max],
        "portion_is_assumed": portion_is_assumed,
        "portion_size": portion_size,
        "portion_fill_ratio": portion_fill_ratio,
        "volume_cm3": volume_cm3,
        "density_g_per_cm3": density_g_per_cm3,
        "portion_method": portion_method,
        "carbs_g": carbs_g,
        "carbs_verified": carbs_verified,
        "alternatives": [
            {"name": name, "probability": round(p, 3)} for name, p in predictions[1:]
        ],
    }
    if input_portion_g is not None:
        result["input_portion_g"] = input_portion_g
        result["weight_state"] = weight_state.strip().lower()
        result["raw_to_cooked_factor"] = raw_to_cooked_factor
    return _apply_sides(result, sides)
