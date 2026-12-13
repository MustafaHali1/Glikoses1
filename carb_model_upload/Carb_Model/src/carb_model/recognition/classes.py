"""Central class registry for Food-101, TurkishFoods-25, and custom dishes."""

from __future__ import annotations

from pathlib import Path

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}

# Food-101 classes (alphabetical – same order torchvision uses internally)
FOOD101_CLASSES: tuple[str, ...] = (
    "apple_pie", "baby_back_ribs", "baklava", "beef_carpaccio", "beef_tartare",
    "beet_salad", "beignets", "bibimbap", "bread_pudding", "breakfast_burrito",
    "bruschetta", "caesar_salad", "cannoli", "caprese_salad", "carrot_cake",
    "ceviche", "cheesecake", "cheese_plate", "chicken_curry", "chicken_quesadilla",
    "chicken_wings", "chocolate_cake", "chocolate_mousse", "churros",
    "clam_chowder", "club_sandwich", "crab_cakes", "creme_brulee",
    "croque_madame", "cup_cakes", "deviled_eggs", "donuts", "dumplings",
    "edamame", "eggs_benedict", "escargots", "falafel", "filet_mignon",
    "fish_and_chips", "foie_gras", "french_fries", "french_onion_soup",
    "french_toast", "fried_calamari", "fried_rice", "frozen_yogurt",
    "garlic_bread", "gnocchi", "greek_salad", "grilled_cheese_sandwich",
    "grilled_salmon", "guacamole", "gyoza", "hamburger", "hot_and_sour_soup",
    "hot_dog", "huevos_rancheros", "hummus", "ice_cream", "lasagna",
    "lobster_bisque", "lobster_roll_sandwich", "macaroni_and_cheese", "macarons",
    "miso_soup", "mussels", "nachos", "omelette", "onion_rings", "oysters",
    "pad_thai", "paella", "pancakes", "panna_cotta", "peking_duck", "pho",
    "pizza", "pork_chop", "poutine", "prime_rib", "pulled_pork_sandwich",
    "ramen", "ravioli", "red_velvet_cake", "risotto", "samosa", "sashimi",
    "scallops", "seaweed_salad", "shrimp_and_grits", "spaghetti_bolognese",
    "spaghetti_carbonara", "spring_rolls", "steak", "strawberry_shortcake",
    "sushi", "tacos", "takoyaki", "tiramisu", "tuna_tartare", "waffles",
)

# TurkishFoods-25 label index -> canonical slug
TURKISH_LABEL_TO_SLUG: dict[int, str] = {
    0: "asure",
    1: "baklava",  # overlaps with Food-101
    2: "biber_dolmasi",
    3: "borek",
    4: "cig_kofte",
    5: "enginar",
    6: "et_sote",
    7: "gozleme",
    8: "hamsi",
    9: "hunkar_begendi",
    10: "icli_kofte",
    11: "ispanak",
    12: "izmir_kofte",
    13: "karniyarik",
    14: "kebap",
    15: "kisir",
    16: "kuru_fasulye",
    17: "lahmacun",
    18: "lokum",
    19: "manti",
    20: "mucver",
    21: "pirinc_pilavi",
    22: "simit",
    23: "taze_fasulye",
    24: "yaprak_sarma",
}

TURKISH_NEW_SLUGS: tuple[str, ...] = tuple(
    slug for slug in TURKISH_LABEL_TO_SLUG.values() if slug not in FOOD101_CLASSES
)

BASE_CLASSES: tuple[str, ...] = FOOD101_CLASSES + TURKISH_NEW_SLUGS  # 125 classes

# Common folder aliases mapped to canonical class slugs
CLASS_ALIASES: dict[str, str] = {
    "pilav": "pirinc_pilavi",
    "rice": "pirinc_pilavi",
    "dolma": "biber_dolmasi",
    "sarma": "yaprak_sarma",
    "kibbeh": "icli_kofte",
    "sfiha": "lahmacun",
    "tabbouleh": "kisir",
}


def canonicalize_class_name(name: str) -> str:
    """Normalize a folder/class name to its canonical slug."""
    slug = name.strip().lower().replace(" ", "_").replace("-", "_")
    return CLASS_ALIASES.get(slug, slug)


def discover_custom_classes(custom_dir: Path) -> list[str]:
    """Return sorted new class slugs found in non-empty subdirectories of `custom_dir`."""
    if not custom_dir.exists():
        return []

    known = set(BASE_CLASSES)
    discovered: set[str] = set()
    for subdir in custom_dir.iterdir():
        if not subdir.is_dir():
            continue
        has_images = any(
            p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
            for p in subdir.rglob("*")
        )
        if not has_images:
            continue
        slug = canonicalize_class_name(subdir.name)
        if slug not in known:
            discovered.add(slug)
    return sorted(discovered)


def build_class_list(custom_dir: Path | None = None) -> list[str]:
    """Build the ordered class list: 125 base classes + any discovered custom classes."""
    classes = list(BASE_CLASSES)
    if custom_dir is not None:
        classes.extend(discover_custom_classes(custom_dir))
    return classes
