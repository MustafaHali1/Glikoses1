# carb_model

Food recognition and carbohydrate estimation pipeline for global, Turkish, and Levantine/Syrian meals.

## Features
- **Unified Recognition (`125+` classes):** Merges Food-101 (`101` classes), TurkishFoods-25 (`24` unique Turkish dishes + merged `baklava`), and dynamic custom classes from `data/custom/<dish_name>/`.
- **Balanced Training:** Supports `resnet18`, `resnet50`, and `convnext_tiny` with smooth inverse-frequency `WeightedRandomSampler`, cosine LR scheduling, and label smoothing.
- **Portion Estimation (`portion/`):** Heuristic plate-scale + food-density weight estimation (`heuristic_plate_estimate`), with optional manual `--portion` override and `--plate-cm` calibration.
- **Multi-Food & Side Accompaniments:** Optional `--multi` plate region splitting and `--sides` support (`pita_bread`, `ekmek_slice`, `lavash`, `ayran_yogurt`, etc.).
- **Audited Nutrition Table:** `143` classes in `src/carb_model/nutrition/carbs_per_100g.csv` with `verified` flag and USDA FoodData Central / TürKomp sources.
- **Feedback Loop:** `scripts/feedback.py` records user corrections into `data/custom/` and `data/feedback_log.jsonl` for retraining.

## Quick Start

```powershell
# Activate virtual environment
.\.venv\Scripts\Activate.ps1

# Analyze a food photo
python scripts\analyze.py photos\plate.jpg

# Analyze with multi-food detection, plate diameter, and bread/sides
python scripts\analyze.py photos\plate.jpg --multi --plate-cm 26 --sides pita_bread ayran_yogurt

# Analyze with known weight (cooked or raw before cooking)
python scripts\analyze.py photos\plate.jpg --portion 220 --weight-state cooked
python scripts\analyze.py photos\plate.jpg --portion 100 --weight-state raw

# Record a user correction for retraining
python scripts\feedback.py photos\plate.jpg --food pirinc_pilavi --portion 220

# Train unified balanced ResNet50 model
python -u scripts\train.py --epochs 10 --arch resnet50

# Run tests
pytest tests\
```
