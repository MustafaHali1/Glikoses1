"""Benchmark heuristic portion estimation against sample images or a weighed-meals CSV.

Usage:
    python scripts/benchmark_portion.py
    python scripts/benchmark_portion.py --csv data/weighed_meals.csv --plate-cm 26
"""

from __future__ import annotations

import argparse
import csv
from pathlib import Path

from carb_model.config import DATA_DIR, PROJECT_ROOT
from carb_model.portion import DEFAULT_PLATE_DIAMETER_CM, estimate_portion
from carb_model.recognition.predict import predict_image


def benchmark_csv(csv_path: Path, plate_cm: float) -> None:
    """Evaluate portion MAE against a CSV with columns: image_path,food,true_g."""
    errors: list[float] = []
    pct_errors: list[float] = []

    with csv_path.open(newline="", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            img = Path(row["image_path"])
            food = row["food"].strip()
            true_g = float(row["true_g"])
            est = estimate_portion(food, image_path=img, plate_diameter_cm=plate_cm)
            err = abs(est.estimated_g - true_g)
            pct = (err / true_g * 100.0) if true_g > 0 else 0.0
            errors.append(err)
            pct_errors.append(pct)
            print(
                f"{img.name:24s}  {food:16s}  "
                f"true={true_g:6.1f}g  est={est.estimated_g:6.1f}g  err={err:5.1f}g ({pct:4.1f}%)"
            )

    if errors:
        print(
            f"\nSamples: {len(errors)}  "
            f"MAE: {sum(errors) / len(errors):.1f}g  "
            f"MAPE: {sum(pct_errors) / len(pct_errors):.1f}%"
        )


def benchmark_samples(plate_cm: float) -> None:
    """Run portion estimation on built-in sample photos to inspect ranges."""
    candidates = [PROJECT_ROOT / "photos" / "plate.jpg"]
    candidates.extend(sorted((DATA_DIR / "samples").glob("*.jpg"))[:4])
    candidates.extend(sorted((DATA_DIR / "samples_pilav").glob("*.jpg"))[:4])

    for img in candidates:
        if not img.exists():
            continue
        food, conf = predict_image(img, top_k=1)[0]
        est = estimate_portion(food, image_path=img, plate_diameter_cm=plate_cm)
        print(
            f"{img.name:24s}  {food:16s} ({conf:4.0%})  "
            f"est={est.estimated_g:5.1f}g [{est.min_g:.1f}-{est.max_g:.1f}]  "
            f"fill={est.fill_ratio:.2f}  vol={est.volume_cm3:.0f}cm3"
        )


def main() -> None:
    parser = argparse.ArgumentParser(description="Benchmark portion weight estimation.")
    parser.add_argument("--csv", type=Path, default=None, help="Optional weighed-meals CSV.")
    parser.add_argument("--plate-cm", type=float, default=DEFAULT_PLATE_DIAMETER_CM)
    args = parser.parse_args()

    if args.csv is not None:
        benchmark_csv(args.csv, args.plate_cm)
    else:
        benchmark_samples(args.plate_cm)


if __name__ == "__main__":
    main()
