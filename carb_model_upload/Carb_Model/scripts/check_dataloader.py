"""Load one batch and print its shape, to confirm the data pipeline works."""

from carb_model.recognition.data import build_dataloader


def main() -> None:
    loader = build_dataloader("train")
    images, labels = next(iter(loader))
    print(f"images: {tuple(images.shape)}")
    print(f"labels: {tuple(labels.shape)}")


if __name__ == "__main__":
    main()