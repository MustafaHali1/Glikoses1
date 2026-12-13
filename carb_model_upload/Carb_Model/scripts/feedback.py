"""Record a user correction for retraining, or view feedback summary.

Usage:
    python scripts/feedback.py photos/plate.jpg --food pirinc_pilavi --portion 220
    python scripts/feedback.py --summary
"""

import argparse
import json
from pathlib import Path

from carb_model.feedback import load_feedback_summary, record_feedback
from carb_model.pipeline import analyze_image


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Log user corrections to improve future model training."
    )
    parser.add_argument("image", type=Path, nargs="?", default=None)
    parser.add_argument("--food", type=str, help="Correct food class name.")
    parser.add_argument(
        "--portion",
        type=float,
        default=None,
        help="Optional true portion weight in grams.",
    )
    parser.add_argument(
        "--no-predict",
        action="store_true",
        help="Skip running the model before logging the correction.",
    )
    parser.add_argument(
        "--summary",
        action="store_true",
        help="Print summary of all logged feedback and exit.",
    )
    args = parser.parse_args()

    if args.summary:
        print(json.dumps(load_feedback_summary(), indent=2, ensure_ascii=False))
        return

    if args.image is None or not args.food:
        parser.error("Provide <image> and --food <class_name>, or use --summary.")

    predicted_food = None
    predicted_g = None
    if not args.no_predict:
        res = analyze_image(args.image)
        predicted_food = res["food"]
        predicted_g = res["estimated_g"]

    entry = record_feedback(
        image_path=args.image,
        true_food=args.food,
        true_portion_g=args.portion,
        predicted_food=predicted_food,
        predicted_g=predicted_g,
    )
    print(json.dumps(entry.__dict__, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
