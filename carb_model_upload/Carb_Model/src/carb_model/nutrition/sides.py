"""Side dishes, bread, and accompaniments for Turkish & Syrian meals."""

from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class SideItem:
    """Standard serving weight and carbohydrate range for a side/bread."""

    name: str
    default_g: float
    carbs_g_per_100g_min: float
    carbs_g_per_100g_max: float
    note: str


SIDE_ITEMS: dict[str, SideItem] = {
    "pita_bread": SideItem("pita_bread", 60.0, 50.0, 56.0, "1 medium Arabic pita / khubz (~60g)"),
    "ekmek_slice": SideItem("ekmek_slice", 35.0, 48.0, 54.0, "1 slice Turkish white bread (~35g)"),
    "lavash": SideItem("lavash", 50.0, 48.0, 55.0, "1 lavash flatbread (~50g)"),
    "simit_side": SideItem("simit_side", 100.0, 48.0, 58.0, "1 sesame simit (~100g)"),
    "white_rice_side": SideItem("white_rice_side", 150.0, 24.0, 30.0, "1 small side bowl rice (~150g)"),
    "bulgur_side": SideItem("bulgur_side", 150.0, 18.0, 24.0, "1 small side bowl bulgur pilaf (~150g)"),
    "ayran_yogurt": SideItem("ayran_yogurt", 200.0, 2.5, 4.5, "1 glass ayran / plain yogurt (~200g)"),
    "tahini_sauce": SideItem("tahini_sauce", 30.0, 12.0, 18.0, "2 tbsp tahini/tarator (~30g)"),
    "garlic_sauce": SideItem("garlic_sauce", 30.0, 2.0, 6.0, "2 tbsp toum/garlic sauce (~30g)"),
}


def calculate_sides_carbs(
    sides: list[str] | None,
) -> tuple[float, float, float, list[dict]]:
    """Return (total_g, carbs_min, carbs_max, details) for the requested sides."""
    if not sides:
        return (0.0, 0.0, 0.0, [])

    total_g = 0.0
    carbs_min = 0.0
    carbs_max = 0.0
    details: list[dict] = []

    for raw_name in sides:
        key = raw_name.strip().lower().replace(" ", "_").replace("-", "_")
        item = SIDE_ITEMS.get(key)
        if item is None:
            valid = ", ".join(sorted(SIDE_ITEMS))
            raise ValueError(f"Unknown side '{raw_name}'. Available sides: {valid}")

        c_min = item.default_g * item.carbs_g_per_100g_min / 100.0
        c_max = item.default_g * item.carbs_g_per_100g_max / 100.0
        total_g += item.default_g
        carbs_min += c_min
        carbs_max += c_max
        details.append(
            {
                "name": item.name,
                "portion_g": item.default_g,
                "carbs_g": [round(c_min, 1), round(c_max, 1)],
            }
        )

    return (round(total_g, 1), round(carbs_min, 1), round(carbs_max, 1), details)
