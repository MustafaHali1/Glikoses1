"""Food recognition models: pretrained CNN/ConvNeXt backbones with a custom head."""

from __future__ import annotations

from torch import nn
from torchvision.models import (
    ConvNeXt_Tiny_Weights,
    ResNet18_Weights,
    ResNet50_Weights,
    convnext_tiny,
    resnet18,
    resnet50,
)

from carb_model.config import NUM_CLASSES

SUPPORTED_ARCHS = ("resnet18", "resnet50", "convnext_tiny")


def build_model(
    num_classes: int = NUM_CLASSES, arch: str = "resnet18"
) -> nn.Module:
    """Load a pretrained vision backbone and replace its classification head."""
    if arch == "resnet18":
        model = resnet18(weights=ResNet18_Weights.DEFAULT)
        model.fc = nn.Linear(model.fc.in_features, num_classes)
        return model

    if arch == "resnet50":
        model = resnet50(weights=ResNet50_Weights.DEFAULT)
        model.fc = nn.Linear(model.fc.in_features, num_classes)
        return model

    if arch == "convnext_tiny":
        model = convnext_tiny(weights=ConvNeXt_Tiny_Weights.DEFAULT)
        last_linear = model.classifier[2]
        model.classifier[2] = nn.Linear(last_linear.in_features, num_classes)
        return model

    raise ValueError(
        f"Unsupported architecture '{arch}'. Choose from {SUPPORTED_ARCHS}."
    )
