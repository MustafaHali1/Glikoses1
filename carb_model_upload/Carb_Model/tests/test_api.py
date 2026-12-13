import io
from pathlib import Path

from fastapi.testclient import TestClient
from PIL import Image

from carb_model import api
from carb_model.feedback import FeedbackEntry

client = TestClient(api.app)


def _dummy_jpeg_bytes() -> bytes:
    buf = io.BytesIO()
    Image.new("RGB", (64, 64), color=(210, 180, 140)).save(buf, format="JPEG")
    return buf.getvalue()


def test_health_and_classes_endpoints() -> None:
    health_res = client.get("/health")
    assert health_res.status_code == 200
    health_data = health_res.json()
    assert health_data["status"] == "ok"
    assert health_data["num_classes"] >= 125

    classes_res = client.get("/classes")
    assert classes_res.status_code == 200
    classes_data = classes_res.json()
    assert "pirinc_pilavi" in classes_data["foods"]
    assert any(side["name"] == "pita_bread" for side in classes_data["sides"])


def test_analyze_endpoint_passes_params_and_cleans_temp_file(monkeypatch) -> None:
    captured: dict = {}

    def fake_analyze_image(
        image_path: Path,
        portion_g=None,
        plate_cm=26.0,
        multi_food=False,
        sides=None,
        weight_state="cooked",
    ) -> dict:
        captured["exists_during_call"] = image_path.exists()
        captured["temp_path"] = image_path
        captured["portion_g"] = portion_g
        captured["weight_state"] = weight_state
        captured["sides"] = sides
        return {
            "food": "pirinc_pilavi",
            "confidence": 0.95,
            "estimated_g": 250.0,
            "portion_g": [250.0, 250.0],
            "carbs_g": [65.0, 75.0],
            "carbs_verified": True,
        }

    monkeypatch.setattr(api, "analyze_image", fake_analyze_image)

    response = client.post(
        "/analyze",
        files={"file": ("plate.jpg", _dummy_jpeg_bytes(), "image/jpeg")},
        data={
            "portion_g": "100",
            "weight_state": "raw",
            "sides": "pita_bread, ayran_yogurt",
        },
    )

    assert response.status_code == 200
    assert response.json()["food"] == "pirinc_pilavi"
    assert captured["exists_during_call"] is True
    assert not captured["temp_path"].exists()
    assert captured["portion_g"] == 100.0
    assert captured["weight_state"] == "raw"
    assert captured["sides"] == ["pita_bread", "ayran_yogurt"]


def test_analyze_endpoint_rejects_empty_file_and_invalid_portion() -> None:
    empty_res = client.post(
        "/analyze",
        files={"file": ("empty.jpg", b"", "image/jpeg")},
    )
    assert empty_res.status_code == 400

    bad_portion_res = client.post(
        "/analyze",
        files={"file": ("plate.jpg", _dummy_jpeg_bytes(), "image/jpeg")},
        data={"portion_g": "0"},
    )
    assert bad_portion_res.status_code == 400


def test_feedback_endpoint_records_entry(monkeypatch) -> None:
    def fake_record_feedback(
        image_path: Path,
        true_food: str,
        true_portion_g=None,
        predicted_food=None,
        predicted_g=None,
    ) -> FeedbackEntry:
        assert image_path.exists()
        return FeedbackEntry(
            timestamp="2026-12-13T00:00:00+00:00",
            source_image=str(image_path),
            saved_image="data/custom/pirinc_pilavi/sample.jpg",
            true_food=true_food,
            predicted_food=predicted_food,
            true_portion_g=true_portion_g,
            predicted_g=predicted_g,
        )

    monkeypatch.setattr(api, "record_feedback", fake_record_feedback)

    response = client.post(
        "/feedback",
        files={"file": ("plate.jpg", _dummy_jpeg_bytes(), "image/jpeg")},
        data={
            "true_food": "pirinc_pilavi",
            "true_portion_g": "220",
            "predicted_food": "fried_rice",
        },
    )

    assert response.status_code == 200
    body = response.json()
    assert body["true_food"] == "pirinc_pilavi"
    assert body["true_portion_g"] == 220.0
