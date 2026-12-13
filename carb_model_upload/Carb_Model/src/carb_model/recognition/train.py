"""Unified training entry point (delegates to train_combined)."""

from carb_model.recognition.train_combined import (
    evaluate,
    fit_combined,
    train_one_epoch,
)


def fit(num_epochs: int) -> None:
    """Train the unified food recognition model."""
    fit_combined(num_epochs=num_epochs)


__all__ = ["evaluate", "fit", "fit_combined", "train_one_epoch"]
