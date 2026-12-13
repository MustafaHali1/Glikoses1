"""Central place for project-wide paths and constants."""

from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = PROJECT_ROOT / "data"

IMAGE_SIZE = 224
RESIZE_SIZE = 256
BATCH_SIZE = 32
NUM_WORKERS = 2
NUM_CLASSES = 125
LEARNING_RATE = 3e-4
NUM_EPOCHS = 1
LOG_EVERY = 100
CHECKPOINT_DIR = PROJECT_ROOT / "checkpoints"
CHECKPOINT_NAME = "food_combined_resnet50.pt"
NUTRITION_TABLE_PATH = PROJECT_ROOT / "src" / "carb_model" / "nutrition" / "carbs_per_100g.csv"
PORTION_TABLE_PATH = PROJECT_ROOT / "src" / "carb_model" / "portion" / "portions_g.csv"
# Fallback portion range (grams) when a food is missing from the portion table.
DEFAULT_PORTION_GRAMS = (150.0, 300.0)