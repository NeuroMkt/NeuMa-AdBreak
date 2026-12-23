"""Dataset-level quality figures from quality/quality_summary.csv and eqi_channels.csv.

Writes quality/figures/*.png (300 dpi):
  eqi_raw_vs_preprocessed.png, et_validity.png, asr_modified.png, eqi_channels_heatmap.png,
  sync_frame_intervals.png
"""
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402
import pandas as pd  # noqa: E402
from matplotlib.colors import LinearSegmentedColormap  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from neumaad.paths import preprocessed_dir, quality_dir  # noqa: E402

# tables written by run_quality.m, or else the released tables from the PreProcessed download
Q = quality_dir() if (quality_dir() / "quality_summary.csv").is_file() else preprocessed_dir()
OUT = quality_dir() / "figures"
OUT.mkdir(parents=True, exist_ok=True)
S1, S2 = "#257de0", "#f47230"          # categorical slots 1-2 (blue, orange)
INK, GRID = "#333333", "#e5e5e5"
SEQ = LinearSegmentedColormap.from_list("blue", ["#cce3fd", "#84b9f3", "#338ced", "#2370cd", "#0e3d7e"])
plt.rcParams.update({"font.size": 9, "axes.edgecolor": "#9c9c9c", "axes.labelcolor": INK,
                     "xtick.color": INK, "ytick.color": INK, "axes.spines.top": False,
                     "axes.spines.right": False, "axes.grid": True, "grid.color": GRID,
                     "grid.linewidth": 0.6, "axes.axisbelow": True})

T = pd.read_csv(Q / "quality_summary.csv")
C = pd.read_csv(Q / "eqi_channels.csv")
x = np.arange(len(T))


def finish(fig, ax, name, title):
    ax.set_title(title, loc="left", color=INK, fontsize=10)
    ax.set_xticks(x, T.subject, rotation=90, fontsize=7)
    fig.tight_layout()
    fig.savefig(OUT / name, dpi=300)
    plt.close(fig)


# 1 EQI: % clean windows, raw vs pre-processed (paired)
fig, ax = plt.subplots(figsize=(9, 3.2))
ax.vlines(x, T.eqi_pct_clean_raw_video, T.eqi_pct_clean_pre_video, color="#c8c8c8", lw=1)
ax.plot(x, T.eqi_pct_clean_raw_video, "o", ms=5, color=S2, mec="white", mew=1, label="filtered only (before ASR)")
ax.plot(x, T.eqi_pct_clean_pre_video, "o", ms=5, color=S1, mec="white", mew=1, label="pre-processed (bad channels interpolated, ASR)")
ax.set_ylabel("% clean EEG (EQI total score < 3)")
ax.set_ylim(0, 100)
ax.legend(frameon=False, loc="lower right", ncol=2)
finish(fig, ax, "eqi_raw_vs_preprocessed.png", "EEG Quality Index per participant, whole video (1-s windows, all channels)")

# 2 eye-tracking validity
fig, ax = plt.subplots(figsize=(9, 3.2))
w = 0.38
ax.bar(x - w / 2 - 0.01, T.et_pct_valid_any_eye_video, w, color=S1, label="whole video")
ax.bar(x + w / 2 + 0.01, T.et_pct_valid_any_eye_ad, w, color=S2, label="advertisement")
ax.set_ylabel("% samples with valid gaze (≥1 eye)")
ax.set_ylim(min(60, T.et_pct_valid_any_eye_video.min() - 5), 100)
ax.legend(frameon=False, loc="lower right", ncol=2)
finish(fig, ax, "et_validity.png", "Eye-tracking validity before interpolation")

# 3 ASR
fig, ax = plt.subplots(figsize=(9, 3.2))
ax.bar(x - w / 2 - 0.01, T.asr_pct_samples_modified, w, color=S1, label="whole recording")
ax.bar(x + w / 2 + 0.01, T.asr_pct_samples_modified_ad, w, color=S2, label="advertisement")
ax.set_ylabel("% samples modified by ASR")
ax.set_ylim(0, 100)
ax.legend(frameon=False, loc="upper right", ncol=2)
finish(fig, ax, "asr_modified.png", "Artifact Subspace Reconstruction (k = 20, good channels)")

# 4 channel heatmap (pre-processed EQI, % clean windows; interpolated channels hatched)
H = C.pivot(index="subject", columns="channel", values="eqi_pct_clean_pre_video")
I = C.pivot(index="subject", columns="channel", values="interpolated").astype(bool)
chans = C.channel.drop_duplicates().tolist()
H, I = H[chans], I[chans]
SEQR = LinearSegmentedColormap.from_list("blue_r", ["#0e3d7e", "#2370cd", "#338ced", "#84b9f3", "#cce3fd"])
fig, ax = plt.subplots(figsize=(7, 8))
im = ax.imshow(H.values, cmap=SEQR, vmin=0, vmax=100, aspect="auto")
for (r, c) in zip(*np.nonzero(I.values)):
    ax.add_patch(plt.Rectangle((c - 0.5, r - 0.5), 1, 1, fill=False, hatch="////", ec="white", lw=0))
ax.set_xticks(range(len(chans)), chans, rotation=90)
ax.set_yticks(range(len(H)), H.index, fontsize=7)
ax.grid(False)
cb = fig.colorbar(im, ax=ax, shrink=0.6)
cb.set_label("% clean 1-s windows, pre-processed (EQI total < 3)")
ax.set_title("EQI per channel, whole video (hatched: interpolated channel)", loc="left", color=INK, fontsize=10)
fig.tight_layout()
fig.savefig(OUT / "eqi_channels_heatmap.png", dpi=300)
plt.close(fig)

# 5 synchronisation: frame-marker intervals
fig, ax = plt.subplots(figsize=(9, 3.2))
ax.errorbar(x, T.frame_interval_mean_ms, yerr=T.frame_interval_sd_ms, fmt="o", ms=4, color=S1,
            ecolor="#9dc8f7", elinewidth=2, label="mean ± SD")
ax.plot(x, T.frame_interval_max_ms, "_", ms=8, mew=2, color=S2, label="maximum")
ax.axhline(1000 / 15, color="#9c9c9c", lw=1, ls="--")
ax.text(len(T) - 0.5, 1000 / 15 + 0.5, "66.7 ms (15 fps)", ha="right", va="bottom", fontsize=7, color=INK)
ax.set_ylabel("frame-marker interval (ms)")
ax.legend(frameon=False, loc="upper left", ncol=2)
finish(fig, ax, "sync_frame_intervals.png", "Video frame markers (one LSL marker per frame)")
print("figures written to", OUT)
