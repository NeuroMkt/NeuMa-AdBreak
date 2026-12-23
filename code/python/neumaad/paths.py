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


# Data locations. Two layouts are recognised:
#   release layout : data/xdf, data/questionnaires, data/derivatives/preprocessed/{mat,h5}
#   download layout: data/raw          (contents of the figshare item "Raw")
#                    data/preprocessed (contents of the figshare item "PreProcessed")
QUESTIONNAIRE_NAME = "NeuMa-AdBreak_Questionnaire.xlsx"


def _release_layout() -> bool:
    return (data_dir() / "xdf").is_dir()


def xdf_dir() -> Path:
    """Folder with the raw recordings Sxx.xdf."""
    return data_dir() / ("xdf" if _release_layout() else "raw")


def questionnaire_file() -> Path:
    """The questionnaire workbook."""
    return data_dir() / ("questionnaires" if _release_layout() else "raw") / QUESTIONNAIRE_NAME


def preprocessed_dir() -> Path:
    """Folder holding mat/ and h5/ with the released pre-processed files."""
    return data_dir() / ("derivatives/preprocessed" if _release_layout() else "preprocessed")


def output_dir() -> Path:
    """Where the pre-processing pipeline writes mat/, h5/ and preprocessing_log.csv: the release
    folder itself, or data/reproduced (so that downloaded files are never overwritten)."""
    return preprocessed_dir() if _release_layout() else data_dir() / "reproduced"


def quality_dir() -> Path:
    """Where quality_summary.csv and eqi_channels.csv are written (and read by quality_figures.py)."""
    return RELEASE_ROOT / "quality"
