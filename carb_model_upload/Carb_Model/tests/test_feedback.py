"""Tests for the user feedback loop."""

from pathlib import Path

from PIL import Image

from carb_model.feedback import load_feedback_summary, record_feedback


def test_record_feedback_copies_image_and_logs_summary(tmp_path: Path):
    src_img = tmp_path / "meal.jpg"
    Image.new("RGB", (32, 32), color=(200, 180, 120)).save(src_img)

    custom_dir = tmp_path / "custom"
    log_path = tmp_path / "feedback_log.jsonl"

    entry = record_feedback(
        image_path=src_img,
        true_food="pilav",  # alias -> pirinc_pilavi
        true_portion_g=210.0,
        predicted_food="fried_rice",
        predicted_g=250.0,
        custom_dir=custom_dir,
        log_path=log_path,
    )

    assert entry.true_food == "pirinc_pilavi"
    assert Path(entry.saved_image).exists()
    assert Path(entry.saved_image).parent == custom_dir / "pirinc_pilavi"

    summary = load_feedback_summary(log_path)
    assert summary["total_entries"] == 1
    assert summary["classes"] == {"pirinc_pilavi": 1}
    assert summary["mean_abs_portion_error_g"] == 40.0
