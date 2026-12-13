"""3D food volume estimation from a single photo using dish segmentation & plate scale."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

DEFAULT_PLATE_DIAMETER_CM = 26.0


@dataclass(frozen=True)
class VolumeEstimate:
    """Estimated 3D geometry of the food in the image."""

    fill_ratio: float
    area_cm2: float
    mean_height_cm: float
    volume_cm3: float
    plate_diameter_cm: float


def segment_food_mask(rgb: np.ndarray) -> np.ndarray:
    """Return a boolean foreground mask of the dish/food in an RGB (H, W, 3) array."""
    h, w = rgb.shape[:2]
    mask = np.zeros((h, w), np.uint8)
    bgd_model = np.zeros((1, 65), np.float64)
    fgd_model = np.zeros((1, 65), np.float64)

    margin_x = max(1, int(w * 0.12))
    margin_y = max(1, int(h * 0.12))
    rect = (margin_x, margin_y, w - 2 * margin_x, h - 2 * margin_y)

    try:
        cv2.grabCut(rgb, mask, rect, bgd_model, fgd_model, 2, cv2.GC_INIT_WITH_RECT)
        fg_mask = (mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)
        ratio = float(fg_mask.mean())
        if 0.02 <= ratio <= 0.95:
            return fg_mask
    except cv2.error:
        pass

    # Fallback: center-vs-border color distance
    border = np.concatenate(
        [rgb[:16].reshape(-1, 3), rgb[-16:].reshape(-1, 3)], axis=0
    ).astype(np.float32)
    bg_mean = border.mean(axis=0)
    dist = np.linalg.norm(rgb.astype(np.float32) - bg_mean, axis=2)
    return dist > 25.0


def _detect_plate_pixel_diameter(rgb: np.ndarray, fg_mask: np.ndarray) -> float:
    """Estimate the plate's pixel diameter using Hough circles or foreground span."""
    gray = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)
    blurred = cv2.GaussianBlur(gray, (9, 9), 2)
    h, w = gray.shape
    min_dim = min(h, w)

    circles = cv2.HoughCircles(
        blurred,
        cv2.HOUGH_GRADIENT,
        dp=1.2,
        minDist=min_dim * 0.5,
        param1=80,
        param2=45,
        minRadius=int(min_dim * 0.25),
        maxRadius=int(min_dim * 0.49),
    )
    if circles is not None and len(circles[0]) > 0:
        # Pick the circle closest to the image center
        cx_img, cy_img = w / 2.0, h / 2.0
        best = min(
            circles[0],
            key=lambda c: (c[0] - cx_img) ** 2 + (c[1] - cy_img) ** 2,
        )
        return float(best[2] * 2.0)

    # Fallback: assume the plate spans ~78% of the smaller image dimension
    ys, xs = np.where(fg_mask)
    if len(xs) > 0:
        fg_span = max(xs.max() - xs.min(), ys.max() - ys.min())
        return float(max(fg_span * 1.15, min_dim * 0.65))
    return float(min_dim * 0.78)


def _estimate_relative_height_map(rgb: np.ndarray, fg_mask: np.ndarray) -> np.ndarray:
    """Estimate normalized [0, 1] height profile inside the food mask.

    Combines distance-from-edge (mound shape) with local luminance/texture relief.
    """
    mask_u8 = fg_mask.astype(np.uint8)
    dist = cv2.distanceTransform(mask_u8, cv2.DIST_L2, 5)
    max_dist = float(dist.max())
    mound = (dist / max_dist) if max_dist > 0 else np.zeros_like(dist)

    lab = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    l_channel = lab[:, :, 0] / 255.0
    # Combine geometric mound profile (70%) with lighting relief (30%)
    height_rel = np.clip(0.70 * mound + 0.30 * l_channel, 0.0, 1.0)
    return height_rel * fg_mask.astype(np.float32)


def estimate_volume_cm3(
    image_path: Path,
    plate_diameter_cm: float = DEFAULT_PLATE_DIAMETER_CM,
    typical_peak_height_cm: float = 3.5,
) -> VolumeEstimate:
    """Estimate food 3D volume (cm³) from a single photo and plate diameter."""
    if plate_diameter_cm <= 0:
        raise ValueError("plate_diameter_cm must be positive.")

    with Image.open(image_path) as img:
        rgb = np.array(img.convert("RGB").resize((256, 256), Image.Resampling.BILINEAR))

    fg_mask = segment_food_mask(rgb)
    fill_ratio = float(fg_mask.mean())

    plate_px = _detect_plate_pixel_diameter(rgb, fg_mask)
    cm_per_px = plate_diameter_cm / max(plate_px, 1.0)
    px_area_cm2 = cm_per_px ** 2

    area_cm2 = float(fg_mask.sum()) * px_area_cm2

    height_rel = _estimate_relative_height_map(rgb, fg_mask)
    fg_pixels = int(fg_mask.sum())
    if fg_pixels > 0:
        mean_height_cm = float(height_rel.sum() / fg_pixels) * typical_peak_height_cm
    else:
        mean_height_cm = 0.0

    volume_cm3 = area_cm2 * mean_height_cm

    return VolumeEstimate(
        fill_ratio=round(fill_ratio, 3),
        area_cm2=round(area_cm2, 1),
        mean_height_cm=round(mean_height_cm, 2),
        volume_cm3=round(volume_cm3, 1),
        plate_diameter_cm=round(plate_diameter_cm, 1),
    )
