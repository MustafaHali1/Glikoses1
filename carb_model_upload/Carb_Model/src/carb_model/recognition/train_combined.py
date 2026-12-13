"""Training loop for the combined Food-101 + TurkishFoods-25 + custom model."""

from __future__ import annotations

import torch
from torch import nn
from torch.optim import AdamW
from torch.optim.lr_scheduler import CosineAnnealingLR
from torch.utils.data import DataLoader

from carb_model.config import (
    BATCH_SIZE,
    CHECKPOINT_DIR,
    LEARNING_RATE,
    LOG_EVERY,
    NUM_WORKERS,
)
from carb_model.device import get_device
from carb_model.recognition.data_combined import (
    build_balanced_sampler,
    build_combined_datasets,
)
from carb_model.recognition.model import build_model

COMBINED_CHECKPOINT_NAME = "food_combined_resnet18.pt"


def train_one_epoch(
    model: nn.Module,
    loader: DataLoader,
    optimizer: torch.optim.Optimizer,
    criterion: nn.Module,
    device: torch.device,
) -> float:
    """Run one pass over the training data and return the average loss."""
    model.train()
    total_loss = 0.0
    for step, (images, labels) in enumerate(loader, start=1):
        images, labels = images.to(device), labels.to(device)
        optimizer.zero_grad()
        loss = criterion(model(images), labels)
        loss.backward()
        optimizer.step()
        total_loss += loss.item()
        if step % LOG_EVERY == 0:
            print(f"  step {step}/{len(loader)}  loss {total_loss / step:.3f}")
    return total_loss / len(loader)


@torch.no_grad()
def evaluate(model: nn.Module, loader: DataLoader, device: torch.device) -> float:
    """Return top-1 accuracy on the given loader."""
    model.eval()
    correct = 0
    total = 0
    for images, labels in loader:
        preds = model(images.to(device)).argmax(dim=1).cpu()
        correct += (preds == labels).sum().item()
        total += labels.size(0)
    return correct / total if total else 0.0


def _load_checkpoint_state(
    checkpoint_path, model: nn.Module, device: torch.device
) -> bool:
    """Load state_dict from either a metadata dict or a raw state_dict."""
    raw = torch.load(checkpoint_path, map_location=device, weights_only=True)
    state = raw["state_dict"] if isinstance(raw, dict) and "state_dict" in raw else raw
    try:
        model.load_state_dict(state)
        return True
    except RuntimeError:
        return False


def fit_combined(
    num_epochs: int = 10,
    arch: str = "resnet50",
    balanced: bool = True,
    lr: float = LEARNING_RATE,
    checkpoint_name: str | None = None,
) -> None:
    """Train the combined model with class balancing, cosine LR, and label smoothing."""
    device = get_device()
    train_ds, classes, train_parts = build_combined_datasets("train")
    test_ds, _, test_parts = build_combined_datasets("test")
    num_classes = len(classes)

    model = build_model(num_classes=num_classes, arch=arch).to(device)

    all_targets: list[int] = []
    for ds in train_parts.values():
        all_targets.extend(ds.targets)  # type: ignore[attr-defined]

    sampler = build_balanced_sampler(all_targets) if balanced else None
    pin = torch.cuda.is_available()
    train_loader = DataLoader(
        train_ds,
        batch_size=BATCH_SIZE,
        shuffle=not balanced,
        sampler=sampler,
        num_workers=NUM_WORKERS,
        pin_memory=pin,
    )
    test_loader = DataLoader(
        test_ds,
        batch_size=BATCH_SIZE,
        shuffle=False,
        num_workers=NUM_WORKERS,
        pin_memory=pin,
    )
    turkish_test_loader = DataLoader(
        test_parts["turkishfoods25"],
        batch_size=BATCH_SIZE,
        shuffle=False,
        num_workers=NUM_WORKERS,
        pin_memory=pin,
    )

    ckpt_file = checkpoint_name or f"food_combined_{arch}.pt"
    checkpoint_path = CHECKPOINT_DIR / ckpt_file
    CHECKPOINT_DIR.mkdir(exist_ok=True)

    best_accuracy = 0.0
    if checkpoint_path.exists():
        if not _load_checkpoint_state(checkpoint_path, model, device):
            raise SystemExit(
                f"{ckpt_file} does not match the current classes or architecture. "
                "Rename or move it before training a new model."
            )
        best_accuracy = evaluate(model, test_loader, device)
        turkish_acc = evaluate(model, turkish_test_loader, device)
        print(
            f"resumed from {ckpt_file} — overall: {best_accuracy:.1%}  "
            f"turkish: {turkish_acc:.1%}"
        )
        
    criterion = nn.CrossEntropyLoss(label_smoothing=0.1)
    optimizer = AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    scheduler = CosineAnnealingLR(optimizer, T_max=max(1, num_epochs))

    print(
        f"Combined dataset — arch: {arch}  balanced: {balanced}  "
        f"train: {len(train_ds):,}  test: {len(test_ds):,}  classes: {num_classes}"
    )

    for epoch in range(1, num_epochs + 1):
        print(f"\nepoch {epoch}/{num_epochs}")
        loss = train_one_epoch(model, train_loader, optimizer, criterion, device)
        scheduler.step()

        accuracy = evaluate(model, test_loader, device)
        turkish_acc = evaluate(model, turkish_test_loader, device)
        print(
            f"epoch {epoch}: loss {loss:.3f}  "
            f"overall test acc {accuracy:.1%}  turkish test acc {turkish_acc:.1%}"
        )

        if accuracy > best_accuracy:
            best_accuracy = accuracy
            torch.save(
                {
                    "state_dict": model.state_dict(),
                    "classes": classes,
                    "arch": arch,
                    "overall_accuracy": accuracy,
                    "turkish_accuracy": turkish_acc,
                },
                checkpoint_path,
            )
            print(f"  ✓ saved new best checkpoint → {checkpoint_path}")
