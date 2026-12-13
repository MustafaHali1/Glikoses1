"""FastAPI server exposing food recognition, portion estimation, and carb calculation."""

from __future__ import annotations

import tempfile
from dataclasses import asdict
from pathlib import Path

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware

from carb_model.config import CHECKPOINT_DIR, CHECKPOINT_NAME
from carb_model.feedback import record_feedback
from carb_model.nutrition.sides import SIDE_ITEMS
from carb_model.pipeline import analyze_image
from carb_model.portion import DEFAULT_PLATE_DIAMETER_CM
from carb_model.recognition.classes import BASE_CLASSES
from carb_model.recognition.predict import load_class_names

app = FastAPI(
    title="carb_model API",
    version="0.1.0",
    description=(
        "Food recognition, portion estimation (auto or user raw/cooked grams), "
        "and carbohydrate calculation API for mobile & web clients."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def _parse_sides(sides: str | None) -> list[str] | None:
    """Parse a comma-separated sides string into a normalized list or None."""
    if not sides:
        return None
    parsed = [item.strip() for item in sides.split(",") if item.strip()]
    return parsed or None


async def _save_upload_to_temp(upload: UploadFile) -> Path:
    """Persist an uploaded image to a temporary file and return its path."""
    contents = await upload.read()
    if not contents:
        raise HTTPException(status_code=400, detail="Uploaded file is empty.")

    suffix = Path(upload.filename or "upload.jpg").suffix or ".jpg"
    with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
        tmp.write(contents)
        return Path(tmp.name)


def _get_active_classes() -> tuple[bool, list[str]]:
    """Return (checkpoint_exists, class_names) for the configured checkpoint."""
    checkpoint_path = CHECKPOINT_DIR / CHECKPOINT_NAME
    checkpoint_exists = checkpoint_path.exists()
    classes = (
        load_class_names(checkpoint_path) if checkpoint_exists else list(BASE_CLASSES)
    )
    return checkpoint_exists, classes


@app.get("/health")
def health() -> dict:
    """Report server readiness and active checkpoint status."""
    checkpoint_exists, classes = _get_active_classes()
    return {
        "status": "ok",
        "checkpoint": CHECKPOINT_NAME,
        "checkpoint_exists": checkpoint_exists,
        "num_classes": len(classes),
    }


@app.get("/classes")
def list_classes() -> dict:
    """Return supported food classes and optional side/bread items."""
    _, foods = _get_active_classes()
    sides = [
        {
            "name": item.name,
            "default_g": item.default_g,
            "carbs_g_per_100g": [item.carbs_g_per_100g_min, item.carbs_g_per_100g_max],
            "note": item.note,
        }
        for item in SIDE_ITEMS.values()
    ]
    return {"foods": foods, "sides": sides}


@app.post("/analyze")
async def analyze(
    file: UploadFile = File(..., description="Food photo (JPEG/PNG/WEBP)"),
    portion_g: float | None = Form(
        default=None,
        description="Optional user-known portion weight in grams.",
    ),
    weight_state: str = Form(
        default="cooked",
        description="Whether portion_g is 'cooked' or 'raw' (before cooking).",
    ),
    plate_cm: float = Form(
        default=DEFAULT_PLATE_DIAMETER_CM,
        description="Assumed plate diameter in cm when portion_g is omitted.",
    ),
    multi_food: bool = Form(
        default=False,
        description="Enable multi-dish segmentation mode when portion_g is omitted.",
    ),
    sides: str | None = Form(
        default=None,
        description="Optional comma-separated side items (e.g. 'pita_bread,ayran_yogurt').",
    ),
) -> dict:
    """Analyze a food photo and return dish, portion, and carbohydrate estimates."""
    if portion_g is not None and portion_g <= 0:
        raise HTTPException(status_code=400, detail="portion_g must be greater than 0.")
    if plate_cm <= 0:
        raise HTTPException(status_code=400, detail="plate_cm must be greater than 0.")

    tmp_path = await _save_upload_to_temp(file)
    try:
        return analyze_image(
            image_path=tmp_path,
            portion_g=portion_g,
            plate_cm=plate_cm,
            multi_food=multi_food,
            sides=_parse_sides(sides),
            weight_state=weight_state,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    finally:
        tmp_path.unlink(missing_ok=True)


@app.post("/feedback")
async def submit_feedback(
    file: UploadFile = File(..., description="Food photo to store for retraining"),
    true_food: str = Form(..., description="Correct dish class name"),
    true_portion_g: float | None = Form(default=None, description="Actual weight in grams"),
    predicted_food: str | None = Form(default=None, description="Model's predicted class"),
    predicted_g: float | None = Form(default=None, description="Model's predicted weight"),
) -> dict:
    """Record a user correction for future retraining and portion calibration."""
    tmp_path = await _save_upload_to_temp(file)
    try:
        entry = record_feedback(
            image_path=tmp_path,
            true_food=true_food,
            true_portion_g=true_portion_g,
            predicted_food=predicted_food,
            predicted_g=predicted_g,
        )
        return asdict(entry)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    finally:
        tmp_path.unlink(missing_ok=True)
