"""Analyze a food photo: python scripts\\analyze.py photos\\plate.jpg [--multi] [--sides pita_bread]"""

import argparse
import json
from pathlib import Path

from carb_model.nutrition.sides import SIDE_ITEMS
from carb_model.pipeline import analyze_image
from carb_model.portion import DEFAULT_PLATE_DIAMETER_CM


def main() -> None:
    parser = argparse.ArgumentParser(description="Estimate carbs from a food photo.")
    parser.add_argument("image", type=Path)
    parser.add_argument(
        "--portion",
        type=float,
        default=None,
        help="Optional known portion weight in grams.",
    )
    parser.add_argument(
        "--weight-state",
        type=str,
        default="cooked",
        choices=("cooked", "raw"),
        help="Whether --portion was weighed before ('raw') or after ('cooked') cooking.",
    )
    parser.add_argument(
        "--plate-cm",
        type=float,
        default=DEFAULT_PLATE_DIAMETER_CM,
        help="Reference plate diameter in cm (default: 26.0).",
    )
    parser.add_argument(
        "--multi",
        action="store_true",
        help="Detect multiple dishes on the same plate and sum carbs.",
    )
    parser.add_argument(
        "--sides",
        nargs="+",
        default=None,
        choices=sorted(SIDE_ITEMS),
        help="Optional bread/side accompaniments eaten with the meal.",
    )
    args = parser.parse_args()
    print(
        json.dumps(
            analyze_image(
                args.image,
                portion_g=args.portion,
                plate_cm=args.plate_cm,
                multi_food=args.multi,
                sides=args.sides,
                weight_state=args.weight_state,
            ),
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
