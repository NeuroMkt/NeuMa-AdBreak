"""Load a NeuMa-AdBreak XDF recording (EEG, eye tracking, frame markers) and segment it.

Index convention (Python): 0-based, half-open [start, stop).  The MATLAB functions
return the same samples as 1-based inclusive [start, end] (start_matlab = start + 1,
end_matlab = stop).
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
import pandas as pd
import pyxdf

from .paths import config_dir

FRAME_RATE = 15.0
START_MARKER, FRAME_MARKER, END_MARKER = "Arxi", "frame", "telos"
ET_TRUE_RATE = 120.0  # Tobii Pro Fusion; original XDF headers state 600 Hz
SCALP_CHANNELS = ["Fp1", "Fp2", "F7", "F3", "Fz", "F4", "F8", "T3", "C3", "Cz", "C4", "T4",
                  "T5", "P3", "Pz", "P4", "T6", "O1", "O2"]
CROP_MARGIN_S = 20.0  # samples further than this before 'Arxi' / after 'telos' are dropped


def _labels(info):
    try:
        return [c["label"][0] for c in info["desc"][0]["channels"][0]["channel"]]
    except (KeyError, IndexError, TypeError):
        return []


def load_recording(path, crop_margin_s: float | None = CROP_MARGIN_S, verbose: bool = False) -> dict:
    """Read one XDF file (pyxdf, clock sync + dejittering on, as MATLAB load_xdf).

    Returns a dict with keys 'eeg', 'et' and 'markers'.  'eeg'/'et' hold
    data (n_channels x n_samples, float64), times (LSL seconds), labels,
    fs (nominal, ET corrected to 120 Hz) and fs_effective.  'markers' holds labels,
    times and frame_times (onsets of the video frames, one per 'frame' marker).
    With crop_margin_s set, samples outside [Arxi - margin, telos + margin] are
    dropped (removes the late post-session fragment of S01; no effect otherwise).
    """
    streams, _ = pyxdf.load_xdf(str(path), dejitter_timestamps=True, verbose=verbose)
    rec = {"file": Path(path).name}
    for s in streams:
        info, typ = s["info"], s["info"]["type"][0]
        if typ == "Markers":
            labels = [m[0] for m in s["time_series"]]
            t = np.asarray(s["time_stamps"], dtype=float)
            rec["markers"] = {"labels": labels, "times": t}
        elif typ in ("EEG", "Eyetracker"):
            key = "eeg" if typ == "EEG" else "et"
            x = np.asarray(s["time_series"], dtype=np.float64).T
            if x.ndim != 2 or x.size == 0:
                x = np.zeros((int(info["channel_count"][0]), 0))
            fs_nom = float(info["nominal_srate"][0])
            rec[key] = {
                "data": x,
                "times": np.asarray(s["time_stamps"], dtype=float),
                "labels": _labels(info),
                "fs": ET_TRUE_RATE if key == "et" else fs_nom,
                "fs_header": fs_nom,
                "fs_effective": float(info.get("effective_srate", np.nan) or np.nan),
            }
    m = rec["markers"]
    lab = np.array(m["labels"])
    i0 = int(np.flatnonzero(lab == START_MARKER)[0])
    i1 = int(np.flatnonzero(lab == END_MARKER)[-1])
    m["frame_times"] = m["times"][lab == FRAME_MARKER]
    m["start_time"], m["end_time"] = m["times"][i0], m["times"][i1]
    m["n_frames"] = int(m["frame_times"].size)
    if crop_margin_s is not None:
        for key in ("eeg", "et"):
            if key in rec:
                t = rec[key]["times"]
                keep = (t >= m["start_time"] - crop_margin_s) & (t <= m["end_time"] + crop_margin_s)
                rec[key]["n_dropped"] = int((~keep).sum())
                rec[key]["data"], rec[key]["times"] = rec[key]["data"][:, keep], t[keep]
    return rec


def read_ad_timing(path=None) -> pd.DataFrame:
    path = Path(path) if path else config_dir() / "ad_timing.csv"
    return pd.read_csv(path, dtype={"frame_end": str})


def segment_bounds(rec: dict, timing: pd.DataFrame | None = None) -> pd.DataFrame:
    """Onset/offset times and 0-based half-open sample ranges of every segment.

    A segment runs from the onset of frame_start to the onset of frame_end + 1
    (the 'telos' marker for the last frame).  EEG/ET ranges contain the samples with
    onset <= t < offset.  Coverage < 1 means the stream ends (or starts) inside the
    segment (e.g. eye tracking stopped before the end of film part 2).
    The segment layout is chosen by the number of frame markers (config/ad_timing.csv).
    """
    timing = timing if timing is not None else read_ad_timing()
    ft = rec["markers"]["frame_times"]
    nf = ft.size
    if "n_frames_video" in timing:  # per-version layout (V1/V3: 2,871 frames; V2: 2,873)
        timing = timing[timing.n_frames_video == nf]
        if timing.empty:
            raise ValueError(f"no segment layout for a video of {nf} frames")
    rows = []
    for _, r in timing.iterrows():
        f0 = int(r.frame_start)
        f1 = nf if str(r.frame_end) == "end" else int(r.frame_end)
        onset = ft[f0 - 1]
        offset = ft[f1] if f1 < nf else rec["markers"]["end_time"]
        row = {"segment": r.segment, "frame_start": f0, "frame_end": f1,
               "onset": onset, "offset": offset, "duration": offset - onset}
        for key in ("eeg", "et"):
            if key not in rec:
                continue
            t = rec[key]["times"]
            a = int(np.searchsorted(t, onset, side="left"))
            b = int(np.searchsorted(t, offset, side="left"))
            row[f"{key}_start"], row[f"{key}_stop"] = a, b
            expected = (offset - onset) * rec[key]["fs"]
            row[f"{key}_coverage"] = round((b - a) / expected, 4) if expected > 0 else np.nan
        rows.append(row)
    return pd.DataFrame(rows)


def segment(rec: dict, timing: pd.DataFrame | None = None) -> dict:
    """{segment: {'eeg': array, 'eeg_times': array, 'et': array, 'et_times': array}}."""
    b = segment_bounds(rec, timing)
    out = {}
    for _, r in b.iterrows():
        d = {}
        for key in ("eeg", "et"):
            if f"{key}_start" in r:
                sl = slice(int(r[f"{key}_start"]), int(r[f"{key}_stop"]))
                d[key] = rec[key]["data"][:, sl]
                d[f"{key}_times"] = rec[key]["times"][sl]
        out[r.segment] = d
    return out
