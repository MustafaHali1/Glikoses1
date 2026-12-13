"""Print basic facts about Food-101 and save a few samples for a visual check."""

import random

from torchvision.datasets import Food101

from carb_model.config import DATA_DIR

SAMPLES_DIR = DATA_DIR / "samples"
NUM_SAMPLES = 6
SEED = 42


def main() -> None:
    dataset = Food101(root=DATA_DIR, split="train", download=False)
    print(f"classes: {len(dataset.classes)}")
    print(f"first 10 classes: {dataset.classes[:10]}")

    SAMPLES_DIR.mkdir(exist_ok=True)
    rng = random.Random(SEED)
    for index in rng.sample(range(len(dataset)), NUM_SAMPLES):
        image, label = dataset[index]
        name = dataset.classes[label]
        image.save(SAMPLES_DIR / f"{index}_{name}.jpg")
        print(f"saved sample: {name}")


if __name__ == "__main__":
    main()