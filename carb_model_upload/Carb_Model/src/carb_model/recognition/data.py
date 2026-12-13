"""Unified data loading entry point (delegates to data_combined)."""

from torch.utils.data import DataLoader

from carb_model.recognition.data_combined import (
    IMAGENET_MEAN,
    IMAGENET_STD,
    build_combined_dataloader,
    build_transforms,
)


def build_dataloader(split: str) -> DataLoader:
    """Build a DataLoader for the unified dataset ("train" or "test")."""
    return build_combined_dataloader(split=split)


__all__ = [
    "IMAGENET_MEAN",
    "IMAGENET_STD",
    "build_dataloader",
    "build_transforms",
]
