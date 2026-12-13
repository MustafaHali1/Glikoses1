"""Download the Food-101 dataset into the project data directory."""

from torchvision.datasets import Food101

from carb_model.config import DATA_DIR


def main() -> None:
    DATA_DIR.mkdir(exist_ok=True)
    for split in ("train", "test"):
        dataset = Food101(root=DATA_DIR, split=split, download=True)
        print(f"{split}: {len(dataset)} images")


if __name__ == "__main__":
    main()