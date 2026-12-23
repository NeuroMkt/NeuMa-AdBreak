"""Convert the release XDF files to EEG-BIDS with eye tracking (physio) in data/bids.

* EEG: BrainVision (float32, lossless), all 24 DSI-24 channels (19 scalp EEG; A2, X1-X3
  and TRG as MISC), unfiltered, as recorded (data/xdf/Sxx.xdf).
* events.tsv: video start/end markers and the ad/film segments (sample-accurate onsets).
* Eye tracking (BIDS eye-tracking extension, physio): one file per eye
  (recording-eye1 = left, recording-eye2 = right) with timestamp, x_coordinate,
  y_coordinate, pupil_size; time stamps on the EEG time axis (seconds from the first EEG
  sample); raw values, no interpolation.
* participants.tsv (demographics, ad version), phenotype/ (composite questionnaire scores),
  stimuli/ (segment timing and product/offer table).
The BIDS dataset is not part of the release: the raw data can be converted to EEG-BIDS with
this script.

Works in the release folder (input data/xdf and data/questionnaires, output data/bids) and in
the quick-start folder (input data/raw, output data/bids). Every participant whose XDF file is
present is converted.
Usage: python make_bids.py        (needs mne and mne-bids: pip install mne mne-bids)
"""
from __future__ import annotations

import gzip
import io
import json
import shutil
import sys
from pathlib import Path

import mne
import numpy as np
import pandas as pd
from mne_bids import BIDSPath, make_dataset_description, update_sidecar_json, write_raw_bids

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]   # neumaad next to this script (quick start) or one level up (release)
from neumaad import questionnaire as q  # noqa: E402
from neumaad import xdf  # noqa: E402
from neumaad.paths import RELEASE_ROOT, config_dir, data_dir  # noqa: E402

TASK = "adviewing"
BIDS = data_dir() / "bids"
if (data_dir() / "xdf").is_dir():                  # release layout
    XDF_DIR, QUESTIONNAIRE = data_dir() / "xdf", data_dir() / "questionnaires" / "NeuMa-AdBreak_Questionnaire.xlsx"
else:                                              # quick-start layout
    XDF_DIR, QUESTIONNAIRE = data_dir() / "raw", data_dir() / "raw" / "NeuMa-AdBreak_Questionnaire.xlsx"
EEG_JSON = {
    "TaskName": TASK,
    "TaskDescription": "Passive viewing of a 191-s animated film containing a 31.5-s supermarket advertisement "
                       "(four products; three versions differing in offer type and price).",
    "Instructions": "Watch the video.",
    "Manufacturer": "Wearable Sensing",
    "ManufacturersModelName": "DSI-24",
    "CapManufacturer": "Wearable Sensing",
    "CapManufacturersModelName": "DSI-24 dry-electrode headset",
    "EEGReference": "average of the ear-clip electrodes A1 and A2 (A1/2 + A2/2), applied by the amplifier",
    "EEGPlacementScheme": "10-20",
    "PowerLineFrequency": 50,
    "SoftwareFilters": "n/a",
    "HardwareFilters": "n/a",
    "RecordingType": "continuous",
    "MISCChannelCount": 5,
    "SubjectArtefactDescription": "Dry electrodes; see the code release (quality/quality_summary.csv) for "
                                  "per-participant quality metrics and flagged channels.",
}
# Stimulus presentation (BIDS eye-tracking extension). Values marked n/a are to be confirmed.
STIMULUS_PRESENTATION = {
    "ScreenDistance": 0.5,
    "ScreenOrigin": ["top", "left"],
    "ScreenResolution": [1920, 1080],
    "ScreenSize": [0.62, 0.349],
    "OperatingSystem": "Windows",
    "SoftwareName": "Psychtoolbox (MATLAB)",
    "SoftwareRRID": "RRID:SCR_002881",
    "SoftwareVersion": "not recorded",
}
SCREEN_NOTE = ("28-inch LCD monitor (16:9), 1920 x 1080 pixels; ScreenSize (m) is the nominal size of a "
               "28-inch 16:9 display; viewing distance approximately 50 cm. Software versions not recorded.")
ET_COLUMNS = ["timestamp", "x_coordinate", "y_coordinate", "pupil_size"]


def eeg_raw(rec):
    e = rec["eeg"]
    types = ["eeg" if ch not in ("A2", "X1", "X2", "X3", "TRG") else "misc" for ch in e["labels"]]
    info = mne.create_info(e["labels"], e["fs"], types)
    raw = mne.io.RawArray(e["data"] * 1e-6, info, verbose=False)  # uV -> V
    raw.set_meas_date(None)
    t0 = e["times"][0]
    m = rec["markers"]
    b = xdf.segment_bounds(rec)
    on, du, de = [], [], []
    on.append((np.searchsorted(e["times"], m["start_time"]) ) / e["fs"]); du.append(0.0); de.append("video_start")
    for _, r in b.iterrows():
        on.append(r.eeg_start / e["fs"]); du.append((r.eeg_stop - r.eeg_start) / e["fs"]); de.append(r.segment)
    on.append(np.searchsorted(e["times"], m["end_time"]) / e["fs"]); du.append(0.0); de.append("video_end")
    raw.set_annotations(mne.Annotations(on, du, de))
    return raw, t0


def write_eyetracking(rec, t0, bp: BIDSPath):
    et = rec["et"]
    lab = et["labels"]
    for k, eye in ((1, "left"), (2, "right")):
        cols = [lab.index(f"{eye}_x"), lab.index(f"{eye}_y"), lab.index(f"{eye}_pupil")]
        arr = np.column_stack([et["times"] - t0, et["data"][cols].T])
        df = pd.DataFrame(arr, columns=ET_COLUMNS)
        stem = bp.copy().update(recording=f"eye{k}", suffix="physio", extension=".tsv.gz", datatype="eeg")
        stem.mkdir()
        # physio files have no header row; gzip header without file name and time stamp
        with open(stem.fpath, "wb") as raw_f, \
                gzip.GzipFile(filename="", mode="wb", fileobj=raw_f, mtime=0) as gz, \
                io.TextIOWrapper(gz, encoding="utf-8", newline="") as f:
            df.to_csv(f, sep="\t", header=False, index=False, na_rep="n/a", float_format="%.6f")
        sidecar = {
            "TaskName": TASK,
            "PhysioType": "eyetrack",
            "SamplingFrequency": 120,
            "StartTime": float(arr[0, 0]),
            "Columns": ET_COLUMNS,
            "timestamp": {"Description": "LSL time of the sample relative to the first EEG sample", "Units": "s"},
            "x_coordinate": {"Description": "horizontal gaze position on the screen (Tobii active display "
                                            "coordinate system, normalised: 0 = left edge, 1 = right edge)",
                             "Units": "a.u."},
            "y_coordinate": {"Description": "vertical gaze position on the screen (normalised: 0 = top, 1 = bottom)",
                             "Units": "a.u."},
            "pupil_size": {"Description": "pupil diameter", "Units": "mm"},
            "RecordedEye": eye,
            "SampleCoordinateSystem": "gaze-on-screen",
            "SampleCoordinateUnits": "a.u.",
            "EnvironmentCoordinates": "top-left",
            "Manufacturer": "Tobii",
            "ManufacturersModelName": "Tobii Pro Fusion",
            "EyeTrackingMethod": "P-CR",
            "MissingValues": "n/a (no valid gaze or pupil sample)",
            "SoftwareFilters": "n/a",
            "RecordingNotes": "Nominal 120 Hz (the original XDF stream header stated 600 Hz). "
                              "Time stamps are dejittered LSL time stamps synchronised with the EEG.",
        }
        stem.copy().update(extension=".json").fpath.write_text(json.dumps(sidecar, indent=2))


def main():
    if BIDS.exists():
        shutil.rmtree(BIDS)
    proc = q.compute_processed(q.read_raw(QUESTIONNAIRE), rounding="half_away")
    proc = proc[[(XDF_DIR / f"{s}.xdf").is_file() for s in proc.Subject_ID]].reset_index(drop=True)
    subjects = list(proc.Subject_ID)
    if not subjects:
        sys.exit(f"no XDF files found in {XDF_DIR}")
    for sid in subjects:
        rec = xdf.load_recording(XDF_DIR / f"{sid}.xdf", crop_margin_s=None)
        raw, t0 = eeg_raw(rec)
        bp = BIDSPath(subject=sid, task=TASK, root=BIDS, datatype="eeg")
        write_raw_bids(raw, bp, format="BrainVision", allow_preload=True, overwrite=True, verbose=False)
        update_sidecar_json(bp.copy().update(suffix="eeg", extension=".json"), EEG_JSON)
        write_eyetracking(rec, t0, bp)
        print(sid)

    # participants.tsv
    p = pd.read_csv(BIDS / "participants.tsv", sep="\t")
    demo = proc.set_index("Subject_ID")
    p["age"] = [int(demo.loc[s[4:], "Age"]) for s in p.participant_id]
    p["sex"] = [{"Female": "F", "Male": "M"}[demo.loc[s[4:], "Gender"]] for s in p.participant_id]
    p["handedness"] = [{"Right-handed": "R", "Left-handed": "L"}.get(demo.loc[s[4:], "Handedness"], "n/a")
                       for s in p.participant_id]
    p["education"] = [demo.loc[s[4:], "Education"] for s in p.participant_id]
    p["ad_version"] = [demo.loc[s[4:], "Ad_Version"] for s in p.participant_id]
    p = p[["participant_id", "age", "sex", "handedness", "education", "ad_version"]]
    p.to_csv(BIDS / "participants.tsv", sep="\t", index=False, na_rep="n/a")
    (BIDS / "participants.json").write_text(json.dumps({
        "participant_id": {"Description": "release identifier (S01-S45, S35 not used)"},
        "age": {"Description": "age", "Units": "year"},
        "sex": {"Description": "self-reported gender", "Levels": {"F": "female", "M": "male"}},
        "handedness": {"Description": "dominant hand", "Levels": {"R": "right", "L": "left"}},
        "education": {"Description": "highest educational qualification (short label)"},
        "ad_version": {"Description": "advertisement version shown",
                       "Levels": {"V1": "version 1", "V2": "version 2", "V3": "version 3"}},
    }, indent=2))

    # phenotype: composite questionnaire scores (no item-level answers)
    ph = BIDS / "phenotype"; ph.mkdir(exist_ok=True)
    keep = ["Subject_ID", "Supermarket_Visits_Per_Week", "Supermarket_Visit_Duration", "Uses_Shopping_List",
            "Choice_Influence_Price", "Choice_Influence_Brand", "Choice_Influence_Discount",
            "Choice_Influence_Promotion", "Choice_Influence_Recommendations",
            "Impulsive_Buying_Score", "Variety_Seeking_Score", "Utilitarian_Score", "Hedonic_Score",
            "Deal_Seeking_Score", "Ad_Attitude_Score", "Cartoon_Attitude_Score", "Recall_Count"]
    for pre in ["Dettol", "Fairy", "Nestle_Fitness", "Sithon_Honey"]:
        keep += [f"{pre}_{c}" for c in ["Recalled", "On_Offer", "Recalled_Price", "Price_Not_Remembered",
                                         "Attitude_Score", "Familiarity", "Purchase_Intention_Score",
                                         "Purchase_Factors"]]
    t = proc[keep].rename(columns={"Subject_ID": "participant_id"})
    t["participant_id"] = "sub-" + t["participant_id"]
    t.to_csv(ph / "questionnaire.tsv", sep="\t", index=False, na_rep="n/a")
    cb = pd.read_csv(config_dir() / "questionnaire_bids_codebook.csv").set_index("Variable")
    meta = {"MeasurementToolMetadata": {"Description": "NeuMa-AdBreak post-session questionnaire (translated from Greek); "
                                                       "composite scores on a 1-10 scale (rescaled from 1-5), "
                                                       "see data/questionnaires/NeuMa-AdBreak_Questionnaire.xlsx for item-level data."}}
    for c in t.columns[1:]:
        meta[c] = {"Description": str(cb.loc[c].iloc[0]) if c in cb.index else c,
                   "Coding": str(cb.loc[c].iloc[1]) if c in cb.index else ""}
    meta["participant_id"] = {"Description": "release identifier"}
    (ph / "questionnaire.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")

    # stimuli
    st = BIDS / "stimuli"; st.mkdir(exist_ok=True)
    pd.read_csv(config_dir() / "ad_timing.csv", dtype=str).to_csv(st / "ad_timing.tsv", sep="\t", index=False, na_rep="n/a")
    pd.read_csv(config_dir() / "ad_products.csv", dtype=str).to_csv(st / "ad_products.tsv", sep="\t", index=False, na_rep="n/a")

    # events.json: one shared top-level sidecar (per-subject copies removed to avoid overrides)
    ev = json.loads(next(BIDS.glob("sub-*/eeg/*_events.json")).read_text())
    for f in BIDS.glob("sub-*/eeg/*_events.json"):
        f.unlink()
    ev["StimulusPresentation"] = STIMULUS_PRESENTATION
    ev["StimulusPresentationNotes"] = SCREEN_NOTE
    ev.update({
        "trial_type": {"Description": "video markers and segments of the stimulus video; frame ranges per advertisement version in stimuli/ad_timing.tsv",
                       "Levels": {"video_start": "start marker (Arxi), sent before the first frame",
                                  "film_part1": "film before the advertisement",
                                  "ad": "whole advertisement",
                                  "ad_intro": "advertisement intro",
                                  "product1": "Dettol Detergent",
                                  "product2": "Fairy Dish Soap",
                                  "product3": "Nestle Fitness Cereal",
                                  "product4": "Sithon Honey",
                                  "ad_outro": "advertisement outro",
                                  "film_part2": "film after the advertisement",
                                  "video_end": "end marker (telos), sent after the last frame"}}})
    (BIDS / f"task-{TASK}_events.json").write_text(json.dumps(ev, indent=2))
    make_dataset_description(
        path=BIDS, name="NeuMa-AdBreak: EEG and eye tracking during viewing of a video advertisement",
        dataset_type="raw", data_license="CC-BY-4.0", authors=["Fotis P. Kalaganis", "Kostas Georgiadis", "Ioulietta Lazarou", "Kyriakos Riskos",
                 "Eleftheria Matta", "Vangelis P. Oikonomou", "Ioanna Yfantidou", "Dimitris Chantziaras",
                 "Kyriakos Pantouvakis", "Spiros Nikolopoulos", "Nikos A. Laskaris", "Ioannis Kompatsiaris"],
        overwrite=True, verbose=False)
    readme = (RELEASE_ROOT / "config" / "bids_README.md")
    (BIDS / "README").unlink(missing_ok=True)   # mne-bids default; keep only README.md
    (BIDS / "README.md").write_text(readme.read_text(encoding="utf-8") if readme.exists() else
                                    "NeuMa-AdBreak dataset. See the dataset paper and the code release.", encoding="utf-8")
    print("BIDS written to", BIDS)


if __name__ == "__main__":
    main()
