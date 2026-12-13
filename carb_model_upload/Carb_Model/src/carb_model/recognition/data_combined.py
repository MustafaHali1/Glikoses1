"""Combined dataset: Food-101 + TurkishFoods-25 + optional data/custom/<dish>/."""

from __future__ import annotations

import io
from collections import Counter
from pathlib import Path
from typing import Callable

import pandas as pd
import torch
from PIL import Image
from torch.utils.data import (
    ConcatDataset,
    DataLoader,
    Dataset,
    WeightedRandomSampler,
)
from torchvision import transforms
from torchvision.datasets import Food101

from carb_model.config import (
    BATCH_SIZE,
    DATA_DIR,
    IMAGE_SIZE,
    NUM_WORKERS,
    RESIZE_SIZE,
)
from carb_model.recognition.classes import (
    BASE_CLASSES,
    IMAGE_EXTENSIONS,
    TURKISH_LABEL_TO_SLUG,
    TURKISH_NEW_SLUGS,
    build_class_list,
    canonicalize_class_name,
)

# Backward-compatible module constants
ALL_CLASSES: list[str] = list(BASE_CLASSES)
CLASS_TO_IDX: dict[str, int] = {c: i for i, c in enumerate(ALL_CLASSES)}
NUM_COMBINED_CLASSES: int = len(ALL_CLASSES)
_TURKISH_NEW_SLUGS: list[str] = list(TURKISH_NEW_SLUGS)

IMAGENET_MEAN = (0.485, 0.456, 0.406)
IMAGENET_STD = (0.229, 0.224, 0.225)


def build_transforms(train: bool) -> transforms.Compose:
    """Return the image pipeline: stronger augmentation for training, center crop otherwise."""
    if train:
        steps = [
            transforms.RandomResizedCrop(IMAGE_SIZE, scale=(0.75, 1.0)),
            transforms.RandomHorizontalFlip(),
            transforms.ColorJitter(brightness=0.15, contrast=0.15, saturation=0.15),
        ]
    else:
        steps = [
            transforms.Resize(RESIZE_SIZE),
            transforms.CenterCrop(IMAGE_SIZE),
        ]
    steps += [
        transforms.ToTensor(),
        transforms.Normalize(IMAGENET_MEAN, IMAGENET_STD),
    ]
    return transforms.Compose(steps)


class Food101Wrapper(Dataset):
    """Food-101 dataset with labels re-mapped to the combined class index."""

    def __init__(
        self,
        split: str,
        class_to_idx: dict[str, int],
        transform: Callable | None = None,
    ) -> None:
        self._ds = Food101(root=DATA_DIR, split=split, transform=transform, download=False)
        self._remap: list[int] = [class_to_idx[c] for c in self._ds.classes]
        self.targets: list[int] = [self._remap[lbl] for lbl in self._ds._labels]

    def __len__(self) -> int:
        return len(self._ds)

    def __getitem__(self, idx: int):
        image, label = self._ds[idx]
        return image, self._remap[label]


class TurkishFoods25Dataset(Dataset):
    """TurkishFoods-25 dataset loaded from Parquet files."""

    def __init__(
        self,
        split: str,
        class_to_idx: dict[str, int],
        transform: Callable | None = None,
    ) -> None:
        parquet_dir = DATA_DIR / "turkishfoods25"
        fname_map = {
            "train": "train-00000-of-00001.parquet",
            "test": "test-00000-of-00001.parquet",
            "eval": "eval-00000-of-00001.parquet",
        }
        if split not in fname_map:
            raise ValueError(f"split must be one of {list(fname_map)}; got '{split}'")

        df = pd.read_parquet(parquet_dir / fname_map[split])
        self._images: list[dict] = df["image"].tolist()
        raw_labels: list[int] = df["label"].tolist()
        self._transform = transform

        remap = {
            t_label: class_to_idx[slug]
            for t_label, slug in TURKISH_LABEL_TO_SLUG.items()
        }
        self.targets: list[int] = [remap[lbl] for lbl in raw_labels]

    def __len__(self) -> int:
        return len(self.targets)

    def __getitem__(self, idx: int):
        img_dict = self._images[idx]
        image = Image.open(io.BytesIO(img_dict["bytes"])).convert("RGB")
        if self._transform:
            image = self._transform(image)
        return image, self.targets[idx]


class CustomFolderDataset(Dataset):
    """Loads user-added images from data/custom/<class_name>/*."""

    def __init__(
        self,
        custom_dir: Path,
        class_to_idx: dict[str, int],
        split: str = "train",
        val_fraction: float = 0.2,
        transform: Callable | None = None,
    ) -> None:
        self._samples: list[tuple[Path, int]] = []
        self.targets: list[int] = []
        self._transform = transform

        if not custom_dir.exists():
            return

        for subdir in sorted(custom_dir.iterdir()):
            if not subdir.is_dir():
                continue
            slug = canonicalize_class_name(subdir.name)
            if slug not in class_to_idx:
                continue
            label_idx = class_to_idx[slug]
            files = sorted(
                p for p in subdir.rglob("*")
                if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
            )
            if not files:
                continue

            # Deterministic train/test split per custom class
            if len(files) >= 5:
                n_val = max(1, int(len(files) * val_fraction))
                selected = files[:-n_val] if split == "train" else files[-n_val:]
            else:
                selected = files if split == "train" else []

            for f in selected:
                self._samples.append((f, label_idx))
                self.targets.append(label_idx)

    def __len__(self) -> int:
        return len(self._samples)

    def __getitem__(self, idx: int):
        path, label = self._samples[idx]
        with Image.open(path) as img:
            image = img.convert("RGB")
        if self._transform:
            image = self._transform(image)
        return image, label


def build_balanced_sampler(
    targets: list[int], power: float = 0.7
) -> WeightedRandomSampler:
    """Create a WeightedRandomSampler that boosts minority classes smoothly.

    Using `1 / count^power` (power=0.7) lifts Turkish/custom dishes without
    over-repeating very small classes.
    """
    counts = Counter(targets)
    class_weights = {cls: 1.0 / (cnt ** power) for cls, cnt in counts.items()}
    sample_weights = torch.DoubleTensor([class_weights[t] for t in targets])
    return WeightedRandomSampler(
        weights=sample_weights,
        num_samples=len(targets),
        replacement=True,
    )


def build_combined_datasets(
    split: str, include_custom: bool = True
) -> tuple[ConcatDataset, list[str], dict[str, Dataset]]:
    """Return (combined_dataset, class_list, named_parts) for the given split."""
    custom_dir = DATA_DIR / "custom"
    classes = build_class_list(custom_dir if include_custom else None)
    class_to_idx = {c: i for i, c in enumerate(classes)}

    is_train = split == "train"
    tf = build_transforms(train=is_train)

    food101 = Food101Wrapper(split=split, class_to_idx=class_to_idx, transform=tf)
    turkish_split = split if split in ("train", "test") else "eval"
    turkish = TurkishFoods25Dataset(
        split=turkish_split, class_to_idx=class_to_idx, transform=tf
    )

    parts: dict[str, Dataset] = {"food101": food101, "turkishfoods25": turkish}
    datasets_list: list[Dataset] = [food101, turkish]

    if include_custom:
        custom = CustomFolderDataset(
            custom_dir=custom_dir,
            class_to_idx=class_to_idx,
            split=split,
            transform=tf,
        )
        if len(custom) > 0:
            parts["custom"] = custom
            datasets_list.append(custom)

    return ConcatDataset(datasets_list), classes, parts


def build_combined_dataloader(
    split: str, balanced: bool = False, include_custom: bool = True
) -> DataLoader:
    """Build a DataLoader merging Food-101, TurkishFoods-25, and custom dishes."""
    is_train = split == "train"
    combined, _, parts = build_combined_datasets(
        split=split, include_custom=include_custom
    )

    sampler = None
    shuffle = is_train
    if is_train and balanced:
        all_targets: list[int] = []
        for ds in parts.values():
            all_targets.extend(ds.targets)  # type: ignore[attr-defined]
        sampler = build_balanced_sampler(all_targets)
        shuffle = False

    return DataLoader(
        combined,
        batch_size=BATCH_SIZE,
        shuffle=shuffle,
        sampler=sampler,
        num_workers=NUM_WORKERS,
        pin_memory=torch.cuda.is_available(),
    )
