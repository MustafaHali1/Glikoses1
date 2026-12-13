"""Feedback loop: save user corrections for future retraining and portion calibration."""

from __future__ import annotations

import json
import shutil
from collections import Counter
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path

from carb_model.config import DATA_DIR
from carb_model.recognition.classes import canonicalize_class_name

DEFAULT_CUSTOM_DIR = DATA_DIR / "custom"
DEFAULT_FEEDBACK_LOG = DATA_DIR / "feedback_log.jsonl"


@dataclass(frozen=True)
class FeedbackEntry:
    """One recorded user correction for food class and/or portion weight."""

    timestamp: str
    source_image: str
    saved_image: str
    true_food: str
    predicted_food: str | None
    true_portion_g: float | None
    predicted_g: float | None


def record_feedback(
    image_path: Path,
    true_food: str,
    true_portion_g: float | None = None,
    predicted_food: str | None = None,
    predicted_g: float | None = None,
    custom_dir: Path = DEFAULT_CUSTOM_DIR,
    log_path: Path = DEFAULT_FEEDBACK_LOG,
) -> FeedbackEntry:
    """Copy a corrected image into `data/custom/<true_food>/` and log to JSONL."""
    if not image_path.exists():
        raise FileNotFoundError(f"Image not found: {image_path}")
    if true_portion_g is not None and true_portion_g < 0:
        raise ValueError("true_portion_g must be non-negative.")

    canonical_food = canonicalize_class_name(true_food)
    target_dir = custom_dir / canonical_food
    target_dir.mkdir(parents=True, exist_ok=True)

    now = datetime.now(timezone.utc)
    stamp = now.strftime("%Y%m%d_%H%M%S_%f")
    dest_path = target_dir / f"{stamp}_{image_path.name}"
    shutil.copy2(image_path, dest_path)

    entry = FeedbackEntry(
        timestamp=now.isoformat(),
        source_image=str(image_path),
        saved_image=str(dest_path),
        true_food=canonical_food,
        predicted_food=predicted_food,
        true_portion_g=round(float(true_portion_g), 1)
        if true_portion_g is not None
        else None,
        predicted_g=round(float(predicted_g), 1)
        if predicted_g is not None
        else None,
    )

    log_path.parent.mkdir(parents=True, exist_ok=True)
    with log_path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(asdict(entry), ensure_ascii=False) + "\n")

    return entry


def load_feedback_summary(log_path: Path = DEFAULT_FEEDBACK_LOG) -> dict:
    """Summarize logged user corrections and portion error statistics."""
    if not log_path.exists():
        return {"total_entries": 0, "classes": {}, "mean_abs_portion_error_g": None}

    class_counts: Counter[str] = Counter()
    portion_errors: list[float] = []
    total = 0

    with log_path.open("r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            row = json.loads(line)
            total += 1
            class_counts[row["true_food"]] += 1
            if row.get("true_portion_g") is not None and row.get("predicted_g") is not None:
                portion_errors.append(
                    abs(float(row["true_portion_g"]) - float(row["predicted_g"]))
                )

    mean_err = (
        round(sum(portion_errors) / len(portion_errors), 1)
        if portion_errors
        else None
    )
    return {
        "total_entries": total,
        "classes": dict(class_counts.most_common()),
        "mean_abs_portion_error_g": mean_err,
    }
