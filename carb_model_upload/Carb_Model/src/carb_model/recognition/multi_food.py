"""Multi-food region detection: split a mixed plate into distinct food regions."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

import cv2
import numpy as np
import torch
from PIL import Image

from carb_model.device import get_device
from carb_model.portion.depth import segment_food_mask
from carb_model.recognition.data import build_transforms
from carb_model.recognition.predict import load_trained_model


@dataclass(frozen=True)
class FoodRegion:
    """One detected food region in the image."""

    bbox: tuple[int, int, int, int]  # (x1, y1, x2, y2) in original image coords
    area_share: float  # fraction of total foreground food pixels in [0, 1]


@dataclass(frozen=True)
class DetectedFoodItem:
    """Predicted food class and confidence for one region."""

    food: str
    confidence: float
    area_share: float
    bbox: tuple[int, int, int, int]


def detect_food_regions(
    image_path: Path,
    max_regions: int = 4,
    min_share: float = 0.15,
    color_threshold: float = 28.0,
) -> list[FoodRegion]:
    """Segment the dish foreground into 1..max_regions visually distinct regions.

    Uses LAB color + spatial k-means inside the foreground mask. If the dish
    is visually uniform (cluster centers closer than `color_threshold`),
    returns a single region covering the whole foreground.
    """
    with Image.open(image_path) as img:
        orig_w, orig_h = img.size
        rgb = np.array(img.convert("RGB").resize((256, 256), Image.Resampling.BILINEAR))

    fg_mask = segment_food_mask(rgb)
    ys, xs = np.where(fg_mask)
    if len(xs) == 0:
        return [FoodRegion(bbox=(0, 0, orig_w, orig_h), area_share=1.0)]

    scale_x = orig_w / 256.0
    scale_y = orig_h / 256.0

    def _to_orig_bbox(r_ys: np.ndarray, r_xs: np.ndarray) -> tuple[int, int, int, int]:
        x1 = max(0, int(r_xs.min() * scale_x))
        y1 = max(0, int(r_ys.min() * scale_y))
        x2 = min(orig_w, int((r_xs.max() + 1) * scale_x))
        y2 = min(orig_h, int((r_ys.max() + 1) * scale_y))
        return (x1, y1, x2, y2)

    if len(xs) < 200:
        return [FoodRegion(bbox=_to_orig_bbox(ys, xs), area_share=1.0)]

    lab = cv2.cvtColor(rgb, cv2.COLOR_RGB2LAB).astype(np.float32)
    # Feature vector: [L, A, B, 0.15*x, 0.15*y] so color dominates over pure position
    feats = np.column_stack(
        [
            lab[ys, xs, 0],
            lab[ys, xs, 1],
            lab[ys, xs, 2],
            xs.astype(np.float32) * 0.15,
            ys.astype(np.float32) * 0.15,
        ]
    )

    k = min(max_regions, 3)
    criteria = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 15, 1.0)
    _, labels, centers = cv2.kmeans(
        feats, k, None, criteria, 3, cv2.KMEANS_PP_CENTERS
    )
    labels = labels.ravel()

    # Check if color centers are actually distinct (first 3 dims are LAB)
    lab_centers = centers[:, :3]
    max_dist = 0.0
    for i in range(k):
        for j in range(i + 1, k):
            d = float(np.linalg.norm(lab_centers[i] - lab_centers[j]))
            if d > max_dist:
                max_dist = d

    if max_dist < color_threshold:
        return [FoodRegion(bbox=_to_orig_bbox(ys, xs), area_share=1.0)]

    border = np.concatenate(
        [rgb[:12].reshape(-1, 3), rgb[-12:].reshape(-1, 3)], axis=0
    ).astype(np.float32)
    bg_lab = cv2.cvtColor(
        border.mean(axis=0).astype(np.uint8).reshape(1, 1, 3), cv2.COLOR_RGB2LAB
    ).astype(np.float32).ravel()

    total_fg = float(len(xs))
    regions: list[FoodRegion] = []
    for cid in range(k):
        idx = np.where(labels == cid)[0]
        share = len(idx) / total_fg
        if share < min_share:
            continue
        # Skip clusters that match the outer border/plate rim color
        if float(np.linalg.norm(lab_centers[cid] - bg_lab)) < 25.0:
            continue
        regions.append(
            FoodRegion(
                bbox=_to_orig_bbox(ys[idx], xs[idx]),
                area_share=round(share, 3),
            )
        )

    if len(regions) <= 1:
        return [FoodRegion(bbox=_to_orig_bbox(ys, xs), area_share=1.0)]

    # Normalize area_share to sum to 1.0
    share_sum = sum(r.area_share for r in regions)
    return [
        FoodRegion(bbox=r.bbox, area_share=round(r.area_share / share_sum, 3))
        for r in regions
    ]


@torch.no_grad()
def predict_multi_food(
    image_path: Path,
    checkpoint_path: Path | None = None,
    max_regions: int = 4,
) -> list[DetectedFoodItem]:
    """Detect food regions and classify each one, merging identical classes."""
    regions = detect_food_regions(image_path, max_regions=max_regions)
    device = get_device()
    model, class_names = load_trained_model(device, checkpoint_path=checkpoint_path)
    tf = build_transforms(train=False)

    merged: dict[str, DetectedFoodItem] = {}
    with Image.open(image_path) as img:
        rgb_img = img.convert("RGB")
        for region in regions:
            x1, y1, x2, y2 = region.bbox
            crop = rgb_img.crop((x1, y1, max(x1 + 1, x2), max(y1 + 1, y2)))
            batch = tf(crop).unsqueeze(0).to(device)
            probs = model(batch).softmax(dim=1)[0]
            conf, idx = probs.max(dim=0)
            food = class_names[int(idx.item())]
            conf_val = float(conf.item())

            if food in merged:
                prev = merged[food]
                new_share = round(prev.area_share + region.area_share, 3)
                merged[food] = DetectedFoodItem(
                    food=food,
                    confidence=max(prev.confidence, conf_val),
                    area_share=new_share,
                    bbox=prev.bbox,
                )
            else:
                merged[food] = DetectedFoodItem(
                    food=food,
                    confidence=conf_val,
                    area_share=region.area_share,
                    bbox=region.bbox,
                )

    return sorted(merged.values(), key=lambda item: item.area_share, reverse=True)
