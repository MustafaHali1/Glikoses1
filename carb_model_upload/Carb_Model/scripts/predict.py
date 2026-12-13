"""Predict the food in an image: python scripts\\predict.py photos\\plate.jpg"""

import argparse
from pathlib import Path

from carb_model.recognition.predict import predict_image


def main() -> None:
    parser = argparse.ArgumentParser(description="Predict the food in an image.")
    parser.add_argument("image", type=Path)
    args = parser.parse_args()

    for name, probability in predict_image(args.image):
        print(f"{name}: {probability:.1%}")


if __name__ == "__main__":
    main()