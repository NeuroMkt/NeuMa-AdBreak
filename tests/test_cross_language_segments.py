"""MATLAB (neumaad.readRecording/segmentBounds/segmentRecording) and Python (neumaad.xdf)
give the same raw segments. Run tests/export_matlab_segments.m first."""
import sys
from pathlib import Path

import numpy as np
import pytest
import scipy.io as sio

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "code" / "python"))
from neumaad import xdf  # noqa: E402
from neumaad.paths import xdf_dir  # noqa: E402

MAT = ROOT / "tests" / "matlab_segments.mat"
M = sio.loadmat(MAT, squeeze_me=True, struct_as_record=False) if MAT.exists() else {}
SUBJ = sorted(k for k in M if k.startswith("S"))


@pytest.mark.skipif(not MAT.exists(), reason="run export_matlab_segments.m first")
@pytest.mark.parametrize("sid", SUBJ)
def test_segments_identical(sid):
    m = M[sid]
    rec = xdf.load_recording(xdf_dir() / f"{sid}.xdf")
    b = xdf.segment_bounds(rec)
    py = np.column_stack([b.eeg_start + 1, b.eeg_stop, b.et_start + 1, b.et_stop])  # -> 1-based inclusive
    assert np.array_equal(py, m.bounds)
    assert np.max(np.abs(b.onset - m.onset)) < 1e-6 and np.max(np.abs(b.offset - m.offset)) < 1e-6
    assert np.max(np.abs(rec["eeg"]["times"] - m.eeg_times)) < 1e-6
    assert np.max(np.abs(rec["et"]["times"] - m.et_times)) < 1e-6
    if hasattr(m, "ad_eeg"):
        seg = xdf.segment(rec)
        for name in ("ad", "product1"):
            for k in ("eeg", "et"):
                assert np.array_equal(seg[name][k], getattr(m, f"{name}_{k}"), equal_nan=True)
