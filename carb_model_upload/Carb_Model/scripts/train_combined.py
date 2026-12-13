"""Train the combined Food-101 + TurkishFoods-25 + custom model.

Usage:
    python scripts/train_combined.py --epochs 10 --arch resnet50
"""

import argparse

from carb_model.config import LEARNING_RATE
from carb_model.recognition.model import SUPPORTED_ARCHS
from carb_model.recognition.train_combined import fit_combined


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Train the combined food recognition model."
    )
    parser.add_argument("--epochs", type=int, default=10)
    parser.add_argument(
        "--arch",
        type=str,
        default="resnet50",
        choices=SUPPORTED_ARCHS,
        help="Backbone architecture (default: resnet50).",
    )
    parser.add_argument(
        "--no-balance",
        action="store_true",
        help="Disable class-balanced sampling.",
    )
    parser.add_argument("--lr", type=float, default=LEARNING_RATE)
    parser.add_argument("--checkpoint", type=str, default=None)
    args = parser.parse_args()

    fit_combined(
        num_epochs=args.epochs,
        arch=args.arch,
        balanced=not args.no_balance,
        lr=args.lr,
        checkpoint_name=args.checkpoint,
    )


if __name__ == "__main__":
    main()
