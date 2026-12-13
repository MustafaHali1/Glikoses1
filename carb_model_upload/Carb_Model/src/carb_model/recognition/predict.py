"""Inference: predict the food class of a single image."""

from __future__ import annotations

from pathlib import Path

import torch
from PIL import Image
from torch import nn

from carb_model.config import CHECKPOINT_DIR, CHECKPOINT_NAME
from carb_model.device import get_device
from carb_model.recognition.classes import BASE_CLASSES
from carb_model.recognition.data import build_transforms
from carb_model.recognition.model import build_model


def load_class_names(checkpoint_path: Path | None = None) -> list[str]:
    """Return class names from checkpoint metadata if present, else BASE_CLASSES."""
    path = checkpoint_path or (CHECKPOINT_DIR / CHECKPOINT_NAME)
    if path.exists():
        raw = torch.load(path, map_location="cpu", weights_only=True)
        if isinstance(raw, dict) and "classes" in raw:
            return list(raw["classes"])
    return list(BASE_CLASSES)


def load_trained_model(
    device: torch.device, checkpoint_path: Path | None = None
) -> tuple[nn.Module, list[str]]:
    """Build the model matching the saved checkpoint and load its weights."""
    path = checkpoint_path or (CHECKPOINT_DIR / CHECKPOINT_NAME)
    raw = torch.load(path, map_location=device, weights_only=True)

    if isinstance(raw, dict) and "state_dict" in raw:
        classes = list(raw.get("classes", BASE_CLASSES))
        arch = raw.get("arch", "resnet18")
        state = raw["state_dict"]
    else:
        classes = list(BASE_CLASSES)
        arch = "resnet18"
        state = raw

    model = build_model(num_classes=len(classes), arch=arch)
    model.load_state_dict(state)
    return model.to(device).eval(), classes


@torch.no_grad()
def predict_image(
    image_path: Path, top_k: int = 3, checkpoint_path: Path | None = None
) -> list[tuple[str, float]]:
    """Return the top_k (class name, probability) pairs for one image."""
    device = get_device()
    model, class_names = load_trained_model(device, checkpoint_path=checkpoint_path)

    image = Image.open(image_path).convert("RGB")
    batch = build_transforms(train=False)(image).unsqueeze(0).to(device)
    probabilities = model(batch).softmax(dim=1)[0]

    top = probabilities.topk(top_k)
    return [(class_names[i], p.item()) for p, i in zip(top.values, top.indices)]
