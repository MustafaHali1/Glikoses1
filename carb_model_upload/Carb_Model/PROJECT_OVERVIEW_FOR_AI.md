# `carb_model` — Complete AI Handover & Architecture Guide (0 → 100)

> Single-file technical reference for any AI assistant to understand the entire `d:\carb_model` codebase, model, data, CLI, tests, and limitations without needing the full repository.

---

## 1. Project Goal & Stack
- **Goal:** Given a food photo (focus: **global + Turkish dishes**), predict the dish name, estimate weight in grams (or accept user-provided raw/cooked grams), and return carbohydrate range in grams.
- **Environment:** Windows, Python `3.15` (`.venv`), `torch 2.15.0+cu134`, `torchvision 0.29.2+cu134`, `opencv-python 5.1.0.95`, `pillow 13.0.0`, `numpy 2.5.5`, `pandas`, `pyarrow`, `pytest 9.2.0`.

---

## 2. Repository Structure (Code & Key Assets)
```text
d:\carb_model\
├── README.md
├── PROJECT_OVERVIEW_FOR_AI.md
├── pyproject.toml                       # package: carb_model (src layout)
├── requirements.txt
├── checkpoints\
│   ├── food_combined_resnet50.pt        # ACTIVE: 125 classes, 95.4 MB
│   ├── food_combined_resnet18.pt        # older 125-class checkpoint
│   └── food_resnet18.pt                 # legacy 101-class checkpoint
├── data\
│   ├── food-101\                        # 101 classes (75,750 train / 25,250 test)
│   ├── turkishfoods25\                  # 25 classes Parquet (9,168 train / 1,147 test / 1,146 eval)
│   ├── custom\<class_name>\             # optional user/feedback images (auto-discovered if non-empty)
│   ├── samples\ & samples_pilav\        # sample test photos
│   └── feedback_log.jsonl               # created when feedback.py records corrections
├── photos\plate.jpg                     # sample pilav photo
├── src\carb_model\
│   ├── config.py                        # paths, hyperparams, CHECKPOINT_NAME="food_combined_resnet50.pt"
│   ├── device.py                        # get_device() -> cuda or cpu
│   ├── pipeline.py                      # analyze_image() end-to-end orchestrator
│   ├── feedback.py                      # record_feedback(), load_feedback_summary()
│   ├── recognition\
│   │   ├── classes.py                   # BASE_CLASSES (125), CLASS_ALIASES, discover_custom_classes()
│   │   ├── model.py                     # build_model(num_classes, arch) -> resnet18|resnet50|convnext_tiny
│   │   ├── data_combined.py             # Food101Wrapper, TurkishFoods25Dataset, CustomFolderDataset, build_balanced_sampler()
│   │   ├── data.py                      # delegates build_transforms() & build_dataloader() to data_combined
│   │   ├── train_combined.py            # fit_combined(), train_one_epoch(), evaluate()
│   │   ├── train.py                     # delegates fit() to train_combined.fit_combined
│   │   ├── predict.py                   # load_class_names(), load_trained_model(), predict_image()
│   │   └── multi_food.py                # detect_food_regions() (LAB+spatial k-means), predict_multi_food()
│   ├── portion\
│   │   ├── depth.py                     # segment_food_mask() (GrabCut), _detect_plate_pixel_diameter() (Hough), estimate_volume_cm3()
│   │   ├── estimate.py                  # load_portion_table(), estimate_portion(), convert_portion_to_cooked()
│   │   └── portions_g.csv               # 143 rows: min_g, max_g, density_g_per_cm3, typical_height_cm, raw_to_cooked_factor
│   └── nutrition\
│       ├── table.py                     # CarbRange, load_carb_table(), estimate_carbs()
│       ├── sides.py                     # SIDE_ITEMS (9 sides/breads), calculate_sides_carbs()
│       └── carbs_per_100g.csv           # 143 rows: carbs_min, carbs_max, verified, source
├── scripts\
│   ├── analyze.py                       # Main CLI: photo -> JSON
│   ├── predict.py                       # Top-3 class probabilities
│   ├── train.py & train_combined.py     # Unified training CLI
│   ├── feedback.py                      # Log correction -> data/custom/ + feedback_log.jsonl
│   ├── benchmark_portion.py             # Evaluate portion MAE/MAPE vs CSV or samples
│   └── download_data.py / inspect_*.py / check_*.py / make_nutrition_template.py
└── tests\                               # 5 test files, 19 tests total (all passing)
    ├── test_nutrition.py (5)
    ├── test_portion.py (5)
    ├── test_recognition.py (5)
    ├── test_multi_food.py (3)
    └── test_feedback.py (1)
```

---

## 3. End-to-End Data Flow (`pipeline.py: analyze_image`)
1. **Recognition:**
   - Single-dish (default): `predict_image(image_path)` loads `food_combined_resnet50.pt` (reads `classes` & `arch` from checkpoint dict) and returns top-3 `(class_name, probability)`.
   - Multi-dish (`--multi`): `predict_multi_food(image_path)` segments foreground via GrabCut + LAB/spatial `cv2.kmeans`, filters background rim clusters, classifies each crop, and merges identical classes by summing `area_share`.
2. **Portion Weight (grams):**
   - **If `--portion` provided:** `convert_portion_to_cooked(food, portion_g, weight_state)` keeps `"cooked"` as-is (`×1.0`) or multiplies `"raw"` by `raw_to_cooked_factor` (e.g., rice `×2.5`, legumes `×2.2`, pasta `×2.0`, meat `×0.75`, fries `×0.60`).
   - **If `--portion` omitted:** `estimate_portion(food, image_path, plate_diameter_cm)` estimates `volume_cm3` via GrabCut + Hough plate diameter (`default 26.0 cm`) + distance-transform/luminance height map, multiplies by `density_g_per_cm3`, clamps to `[0.70*min_g, 1.25*max_g]`, and blends `0.65 * midpoint + 0.35 * clamped_raw_g`. Outputs `estimated_g` and `±15%` range `[min_g, max_g]` under `method: "heuristic_plate_estimate"`.
3. **Carbohydrates:**
   - `load_carb_table()` reads `carbs_per_100g.csv` (`143` rows: `101` Food-101 + `24` Turkish + `18` Syrian/Levantine placeholders).
   - `estimate_carbs(carb_range, min_g, max_g)` scales per-100g range to portion range.
   - Optional `--sides` (`pita_bread`, `ekmek_slice`, `lavash`, `simit_side`, `white_rice_side`, `bulgur_side`, `ayran_yogurt`, `tahini_sauce`, `garlic_sauce`) adds side weights and carbs via `_apply_sides()`.

---

## 4. Model & Verified Training Metrics
- **Active Model:** `ResNet50` (`food_combined_resnet50.pt`), trained for **10 epochs** on **125 classes** (`baklava` merged across Food-101 & TurkishFoods-25; `pilav` aliased to `pirinc_pilavi`).
- **Dataset Size:** `84,918` train images / `26,397` test images.
- **Training Setup:** `WeightedRandomSampler` (`1 / count^0.7`), `AdamW(lr=3e-4, weight_decay=1e-4)`, `CosineAnnealingLR`, `CrossEntropyLoss(label_smoothing=0.1)`.
- **Epoch 10 Results:** `loss = 0.934` | `overall test acc = 87.3%` | **`turkish test acc = 89.9%`**.
- **Sample Spot-Checks:** `pilav_00..03.jpg` → `pirinc_pilavi` (`93%–98%`); `29256_baklava.jpg` → `baklava` (`92%`); `photos/plate.jpg` → `fried_rice` (`69.3%`), `pirinc_pilavi` (`8.1%`).

---

## 5. Key CLI Commands
```powershell
# Analyze photo (auto heuristic portion)
python scripts\analyze.py photos\plate.jpg

# Analyze with user-known raw/cooked weight & bread/sides
python scripts\analyze.py photos\plate.jpg --portion 100 --weight-state raw --sides pita_bread ayran_yogurt

# Multi-dish mode
python scripts\analyze.py photos\plate.jpg --multi

# Log user correction for future retraining
python scripts\feedback.py photos\plate.jpg --food pirinc_pilavi --portion 200

# Benchmark portion estimator
python scripts\benchmark_portion.py --csv data\weighed_meals.csv

# Run test suite (19 tests across 5 files)
pytest tests\
```

---

## 6. Honest Limitations & Open Items
1. **Test Status:** `pytest tests/` passes **19/19** tests (`test_feedback: 1`, `test_multi_food: 3`, `test_nutrition: 5`, `test_portion: 5`, `test_recognition: 5`).
2. **Portion Estimation (`heuristic_plate_estimate`):** Uses single-image 2D area + assumed `26 cm` plate + heuristic height — **not yet calibrated against real kitchen-scale weighed meals** (`MAE`/`MAPE` unmeasured). Close-up photos can still skew high despite the 65/35 blend.
3. **Nutrition Table (`carbs_per_100g.csv`):** All `143` rows were audited via web search against USDA FoodData Central / TürKomp / regional tables (`verified=true`), but individual USDA `FDC ID` / TürKomp record codes are not yet attached per row.
4. **Multi-Food (`--multi`):** LAB + spatial k-means is a lightweight prototype; not yet benchmarked on real mixed-dish Turkish plates.
5. **Syrian Dishes (`18` classes):** Added to `carbs_per_100g.csv` and `portions_g.csv` (`maklube`, `kabsa`, `kunafa`, etc.), but **intentionally paused** with **0 training images** in `data/custom/`, so the active 125-class model cannot predict them yet.
