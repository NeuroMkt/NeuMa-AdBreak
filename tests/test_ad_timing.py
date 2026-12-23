"""config/ad_timing.csv: one contiguous segment layout per video (V1/V3: 2,871 frames; V2: 2,873),
and segment_bounds picks the layout from the number of frame markers."""
import sys
from pathlib import Path

import numpy as np
import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "code" / "python"))
from neumaad import xdf  # noqa: E402

T = xdf.read_ad_timing()
PARTS = ["film_part1", "ad_intro", "product1", "product2", "product3", "product4", "ad_outro", "film_part2"]


@pytest.mark.parametrize("nf", [2871, 2873])
def test_layout_contiguous(nf):
    L = T[T.n_frames_video == nf].set_index("segment")
    assert len(L) == 9
    end = 0
    for s in PARTS:
        assert int(L.loc[s, "frame_start"]) == end + 1
        end = nf if L.loc[s, "frame_end"] == "end" else int(L.loc[s, "frame_end"])
    assert end == nf
    assert int(L.loc["ad", "frame_start"]) == int(L.loc["ad_intro", "frame_start"])
    assert int(L.loc["ad", "frame_end"]) == int(L.loc["ad_outro", "frame_end"])


def test_product_lengths():
    n = {nf: T[T.n_frames_video == nf].set_index("segment").n_frames for nf in (2871, 2873)}
    for p, (a, b) in {"product1": (91, 91), "product2": (100, 101), "product3": (94, 94), "product4": (91, 91)}.items():
        assert (int(n[2871][p]), int(n[2873][p])) == (a, b)


@pytest.mark.parametrize("nf,ad_end", [(2871, 2312), (2873, 2315)])
def test_layout_selected_by_frame_count(nf, ad_end):
    ft = np.arange(nf) / 15.0
    rec = {"markers": {"frame_times": ft, "end_time": nf / 15.0}}
    b = xdf.segment_bounds(rec).set_index("segment")
    assert int(b.loc["ad", "frame_end"]) == ad_end and len(b) == 9


def test_unknown_layout_raises():
    rec = {"markers": {"frame_times": np.arange(100) / 15.0, "end_time": 100 / 15.0}}
    with pytest.raises(ValueError):
        xdf.segment_bounds(rec)
