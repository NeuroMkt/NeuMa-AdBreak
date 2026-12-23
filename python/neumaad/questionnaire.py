"""NeuMa-AdBreak questionnaire: read the raw (1-5) workbook, derive the pre-processed
(1-10) table and composite scores, and build per-participant structures.

The scoring rules live in config/questionnaire_scoring.json and the advertisement
ground truth in config/ad_products.csv; both are shared with the MATLAB code.
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
import pandas as pd

from .paths import config_dir

RAW_SHEET = "Responses"            # NeuMa-AdBreak_Questionnaire.xlsx
RAW_SHEET_OLD = "Raw Responses"    # pre-release raw workbook
PROCESSED_SHEET = "Cleaned Responses"


# ----------------------------------------------------------------------------- config
def load_scoring(path: str | Path | None = None) -> dict:
    path = Path(path) if path else config_dir() / "questionnaire_scoring.json"
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def load_products(path: str | Path | None = None) -> pd.DataFrame:
    path = Path(path) if path else config_dir() / "ad_products.csv"
    return pd.read_csv(path, encoding="utf-8")


# ----------------------------------------------------------------------------- helpers
def rescale_1to5_to_1to10(x):
    """x10 = 1 + (x5 - 1) * 9/4 (NaN stays NaN)."""
    return 1.0 + (np.asarray(x, dtype=float) - 1.0) * 9.0 / 4.0


def round_half_away(x, ndigits: int = 0):
    """Round half away from zero, computed as MATLAB round(x * 10^n) / 10^n (= Excel ROUND).

    Same floating-point operations as the MATLAB code, so both give identical results.
    """
    x = np.asarray(x, dtype=float)
    f = 10.0 ** ndigits
    t = x * f
    return np.copysign(np.floor(np.abs(t) + 0.5), t) / f


def round_half_even(x, ndigits: int = 2):
    """Ties to even (Python round()); the convention of the original (pre-release) workbook."""
    x = np.atleast_1d(np.asarray(x, dtype=float))
    return np.array([v if np.isnan(v) else round(float(v), ndigits) for v in x])


def _round(x, rounding):
    if rounding is None:
        return np.asarray(x, dtype=float)
    if rounding == "half_away":
        return round_half_away(x, 2)
    if rounding == "half_even":
        return round_half_even(x, 2)
    raise ValueError(rounding)


def mean_ignore_nan(cols) -> np.ndarray:
    """Row mean over a list of item columns, summed sequentially in item order and
    ignoring NaN (as Excel AVERAGE); identical operation order to the MATLAB code."""
    s = np.zeros(len(cols[0])); n = np.zeros(len(cols[0]))
    for c in cols:
        c = np.asarray(c, dtype=float)
        ok = ~np.isnan(c)
        s = s + np.where(ok, c, 0.0)
        n = n + ok
    with np.errstate(invalid="ignore", divide="ignore"):
        return np.where(n > 0, s / n, np.nan)


def read_raw(path) -> pd.DataFrame:
    """Item-level answers (sheet 'Responses' of NeuMa-AdBreak_Questionnaire.xlsx; 'Raw Responses' of the
    pre-release raw workbook)."""
    sheets = pd.ExcelFile(path).sheet_names
    return pd.read_excel(path, sheet_name=RAW_SHEET if RAW_SHEET in sheets else RAW_SHEET_OLD)


def read_processed(path) -> pd.DataFrame:
    return pd.read_excel(path, sheet_name=PROCESSED_SHEET)


# ----------------------------------------------------------------------------- scoring
def compute_processed(raw: pd.DataFrame, cfg: dict | None = None,
                      products: pd.DataFrame | None = None, rounding: str | None = "half_away") -> pd.DataFrame:
    """Build the 'Cleaned Responses' sheet of the pre-processed workbook from the raw
    1-5 workbook (same columns and order as the released workbook).

    rounding: 'half_away' (release workbook: 2 decimals, half away from zero),
              None (full precision; used for the .mat/.h5 structures) or
              'half_even' (convention of the original pre-release workbook).
    """
    cfg = cfg or load_scoring()
    products = products if products is not None else load_products()
    raw = raw.copy()
    out = {}

    scale_items = {it for s in cfg["scales"] for it in s["items"]}
    prod_items = {f"{p['prefix']}_{it}" for p in cfg["products"] for it in cfg["product_rescaled_items"]}
    pi_items = {f"{p['prefix']}_{it}" for p in cfg["products"] for it in cfg["purchase_intention_items"]}
    last_item = {s["items"][-1]: s for s in cfg["scales"]}
    prefixes = [p["prefix"] for p in cfg["products"]]

    rescaled = {c: rescale_1to5_to_1to10(raw[c]) for c in scale_items | prod_items}

    for col in raw.columns:
        if col in pi_items:
            continue  # the four PI entries are summarised by one score
        # ground-truth block goes in front of each product's *_Recalled column
        for pre in prefixes:
            if col == f"{pre}_Recalled":
                gt = _ground_truth(raw["Ad_Version"], pre, products)
                for k, v in gt.items():
                    out[f"{pre}_GroundTruth_{k}"] = v
        if col == "Education":
            out[col] = raw[col].map(lambda s: cfg["education_short_labels"].get(s, s) if isinstance(s, str) else s)
        elif col in rescaled:
            out[col] = rescaled[col]
        else:
            out[col] = raw[col]

        if col in last_item:  # scale composite right after its last item
            s = last_item[col]
            out[s["output"]] = scale_score(raw, s, rounding)
        for pre in prefixes:
            if col == f"{pre}_Attitude_Recommend":
                out[f"{pre}_Attitude_Score"] = attitude_score(raw, pre, cfg, rounding)
            if col == f"{pre}_Familiarity":
                out[f"{pre}_Purchase_Intention_Score"] = purchase_intention_score(raw, pre, cfg)
    return pd.DataFrame(out)


def scale_score(raw: pd.DataFrame, scale: dict, rounding="half_away") -> np.ndarray:
    """Mean of rescaled items after reversing (11 - x) the reverse-coded ones."""
    cols = []
    for it in scale["items"]:
        x10 = rescale_1to5_to_1to10(raw[it])
        cols.append(11.0 - x10 if it in scale["reverse"] else x10)
    return _round(mean_ignore_nan(cols), rounding)


def attitude_score(raw: pd.DataFrame, prefix: str, cfg: dict, rounding="half_away") -> np.ndarray:
    """Mean of the four rescaled product-attitude items (NaN if not recalled)."""
    cols = [rescale_1to5_to_1to10(raw[f"{prefix}_{it}"]) for it in cfg["product_attitude_items"]]
    return _round(mean_ignore_nan(cols), rounding)


def purchase_intention_score(raw: pd.DataFrame, prefix: str, cfg: dict) -> np.ndarray:
    """round(median of the four original 1-5 PI entries) -> rescaled to 1-10."""
    x = np.vstack([np.asarray(raw[f"{prefix}_{it}"], dtype=float) for it in cfg["purchase_intention_items"]])
    with np.errstate(invalid="ignore"):
        med = np.median(x, axis=0)
    return rescale_1to5_to_1to10(round_half_away(med, 0))


def _ground_truth(version: pd.Series, prefix: str, products: pd.DataFrame) -> dict:
    p = products[products.excel_prefix == prefix].set_index("ad_version")
    v = version.astype(str)
    return {
        "Name": v.map(p["product_name"]).to_numpy(),
        "Price": v.map(p["price_eur"]).astype(float).to_numpy(),
        "On_Offer": v.map(p["on_offer"]).to_numpy(),
        "Offer_Type": v.map(p["offer_type"]).to_numpy(),
    }


# ----------------------------------------------------------------------------- per-subject structure
def _num(v):
    try:
        v = float(v)
    except (TypeError, ValueError):
        return float("nan")
    return v


def _txt(v):
    if v is None or (isinstance(v, float) and math.isnan(v)):
        return ""
    return str(v).strip()


def build_subjects(processed: pd.DataFrame, cfg: dict | None = None) -> dict:
    """Per-participant nested dicts holding composite scores only (no item-level answers).

    Layout (identical to the MATLAB structure produced by neumaad.buildSubjects):
      SubjectID, AdVersion
      Demographics: Age, Gender, DominantHand, Education, MaritalStatus, Children
      Profile: ShoppingBehavior{SupermarketVisitsPerWeek, SupermarketVisitDuration, UsesShoppingList},
               ChoiceInfluence{Price, Brand, Discount, Promotion, Recommendations},
               ImpulsiveBuying, VarietySeeking, UtilitarianShopping, HedonicShopping, DealSeeking
      Stimuli: Video{Advertisement{AttitudeScore}, Cartoon{AttitudeScore}},
               Products{RecallCount, Product1..4{GroundTruth{...}, ParticipantResponse{...}}}
    """
    cfg = cfg or load_scoring()
    subjects = {}
    for _, r in processed.iterrows():
        sid = _txt(r["Subject_ID"])
        if not sid:
            continue
        S = {"SubjectID": sid, "AdVersion": _txt(r["Ad_Version"])}
        S["Demographics"] = {
            "Age": _num(r["Age"]), "Gender": _txt(r["Gender"]), "DominantHand": _txt(r["Handedness"]),
            "Education": _txt(r["Education"]), "MaritalStatus": _txt(r["Marital_Status"]),
            "Children": _txt(r["Has_Minor_Children"]),
        }
        prof = {
            "ShoppingBehavior": {
                "SupermarketVisitsPerWeek": _txt(r["Supermarket_Visits_Per_Week"]),
                "SupermarketVisitDuration": _txt(r["Supermarket_Visit_Duration"]),
                "UsesShoppingList": _txt(r["Uses_Shopping_List"]),
            },
            "ChoiceInfluence": {k: _num(r[f"Choice_Influence_{k}"])
                                for k in ["Price", "Brand", "Discount", "Promotion", "Recommendations"]},
        }
        for s in cfg["scales"]:
            if s["struct_field"] not in ("Advertisement", "Cartoon"):
                prof[s["struct_field"]] = _num(r[s["output"]])
        S["Profile"] = prof
        prods = {"RecallCount": _num(r["Recall_Count"])}
        for p in cfg["products"]:
            pre = p["prefix"]
            prods[p["slot"]] = {
                "GroundTruth": {
                    "product_name": _txt(r[f"{pre}_GroundTruth_Name"]),
                    "price": _num(r[f"{pre}_GroundTruth_Price"]),
                    "on_offer": _txt(r[f"{pre}_GroundTruth_On_Offer"]),
                    "offer_type": _txt(r[f"{pre}_GroundTruth_Offer_Type"]),
                },
                "ParticipantResponse": {
                    "recalled": _txt(r[f"{pre}_Recalled"]),
                    "on_offer": _txt(r[f"{pre}_On_Offer"]),
                    "recalled_price": _num(r[f"{pre}_Recalled_Price"]),
                    "price_not_remembered": _txt(r[f"{pre}_Price_Not_Remembered"]),
                    "attitude_score": _num(r[f"{pre}_Attitude_Score"]),
                    "familiarity": _num(r[f"{pre}_Familiarity"]),
                    "purchase_intention_score": _num(r[f"{pre}_Purchase_Intention_Score"]),
                    "purchase_factors": _txt(r[f"{pre}_Purchase_Factors"]),
                },
            }
        S["Stimuli"] = {
            "Video": {"Advertisement": {"AttitudeScore": _num(r["Ad_Attitude_Score"])},
                      "Cartoon": {"AttitudeScore": _num(r["Cartoon_Attitude_Score"])}},
            "Products": prods,
        }
        subjects[sid] = S
    return subjects


def subjects_from_raw(raw_path) -> dict:
    """Raw workbook -> full-precision composite scores -> per-participant structures."""
    return build_subjects(compute_processed(read_raw(raw_path), rounding=None))


def write_processed_workbook(processed: pd.DataFrame, out_path, products: pd.DataFrame | None = None):
    """Write the rebuilt 'Cleaned Responses' (and 'Product Ground Truth') sheets."""
    products = products if products is not None else load_products()
    with pd.ExcelWriter(out_path, engine="openpyxl") as xw:
        processed.to_excel(xw, sheet_name=PROCESSED_SHEET, index=False)
        products.to_excel(xw, sheet_name="Product Ground Truth", index=False)
