"""Locations of config/ and data/: the nearest parent folder of this package that holds
config/ad_timing.csv (the release folder, or a stand-alone quick-start folder)."""
from pathlib import Path


def _root() -> Path:
    for p in Path(__file__).resolve().parents:
        if (p / "config" / "ad_timing.csv").is_file():
            return p
    raise FileNotFoundError("config/ad_timing.csv not found above " + str(Path(__file__).parent))


RELEASE_ROOT = _root()


def config_dir() -> Path:
    return RELEASE_ROOT / "config"


def data_dir() -> Path:
    return RELEASE_ROOT / "data"
