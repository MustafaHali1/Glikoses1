"""Device selection shared by training and inference code."""

import torch


def get_device() -> torch.device:
    """Return the GPU if available, otherwise the CPU."""
    return torch.device("cuda" if torch.cuda.is_available() else "cpu")