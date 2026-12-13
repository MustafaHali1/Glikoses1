"""Run one batch through the model on the GPU to confirm everything is wired up."""

from carb_model.device import get_device
from carb_model.recognition.data import build_dataloader
from carb_model.recognition.model import build_model


def main() -> None:
    device = get_device()
    model = build_model().to(device)

    loader = build_dataloader("train")
    images, _ = next(iter(loader))
    outputs = model(images.to(device))

    print(f"device: {device}")
    print(f"output: {tuple(outputs.shape)}")


if __name__ == "__main__":
    main()