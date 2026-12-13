"""Tests for class registry, custom folder discovery, model factory, and sampler."""

from pathlib import Path

import torch
from PIL import Image

from carb_model.recognition.classes import (
    BASE_CLASSES,
    build_class_list,
    canonicalize_class_name,
    discover_custom_classes,
)
from carb_model.recognition.data_combined import (
    CustomFolderDataset,
    build_balanced_sampler,
)
from carb_model.recognition.model import build_model


def test_base_classes_count_and_uniqueness():
    assert len(BASE_CLASSES) == 125
    assert len(set(BASE_CLASSES)) == 125
    assert "baklava" in BASE_CLASSES
    assert "pirinc_pilavi" in BASE_CLASSES


def test_canonicalize_and_discover_custom_classes(tmp_path: Path):
    assert canonicalize_class_name("pilav") == "pirinc_pilavi"
    assert canonicalize_class_name("Maklube-Dish") == "maklube_dish"

    # Empty folder must be ignored
    (tmp_path / "empty_dish").mkdir()
    # Alias folder with an image maps to existing base class, so not added as new
    pilav_dir = tmp_path / "pilav"
    pilav_dir.mkdir()
    Image.new("RGB", (16, 16)).save(pilav_dir / "a.jpg")

    # Truly new dish with an image is discovered
    maklube_dir = tmp_path / "maklube"
    maklube_dir.mkdir()
    Image.new("RGB", (16, 16)).save(maklube_dir / "1.jpg")

    assert discover_custom_classes(tmp_path) == ["maklube"]
    classes = build_class_list(tmp_path)
    assert len(classes) == 126
    assert classes[-1] == "maklube"


def test_custom_folder_dataset_loads_samples(tmp_path: Path):
    d = tmp_path / "kabsa"
    d.mkdir()
    for i in range(5):
        Image.new("RGB", (32, 32)).save(d / f"{i}.jpg")

    class_to_idx = {"kabsa": 0}
    train_ds = CustomFolderDataset(tmp_path, class_to_idx, split="train")
    test_ds = CustomFolderDataset(tmp_path, class_to_idx, split="test")
    assert len(train_ds) == 4
    assert len(test_ds) == 1


def test_build_model_architectures_output_shape():
    x = torch.randn(2, 3, 224, 224)
    for arch in ("resnet18", "resnet50"):
        m = build_model(num_classes=125, arch=arch).eval()
        with torch.no_grad():
            out = m(x)
        assert out.shape == (2, 125)


def test_balanced_sampler_boosts_minority_class():
    targets = [0] * 100 + [1] * 10
    sampler = build_balanced_sampler(targets)
    assert sampler.weights[100] > sampler.weights[0]
