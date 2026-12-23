"""Every pre-processed .mat file and its .h5 copy hold identical structures and values."""
import sys
from pathlib import Path

import numpy as np
import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "code" / "python"))
from neumaad import io  # noqa: E402
from neumaad.paths import preprocessed_dir  # noqa: E402

PRE = preprocessed_dir()
mats = sorted((PRE / "mat").glob("*_preprocessed.mat"))
pytestmark = pytest.mark.skipif(not mats, reason="pre-processed data not found (see README: data/preprocessed)")


def assert_same(a, b, path=""):
    if isinstance(a, dict):
        assert isinstance(b, dict) and set(a) == set(b), f"{path}: keys {set(a) ^ set(b)}"
        for k in a:
            assert_same(a[k], b[k], f"{path}.{k}")
    elif isinstance(a, (list, str)):
        assert a == b, path
    else:
        a, b = np.asarray(a), np.asarray(b)
        assert a.shape == b.shape and a.dtype == b.dtype, f"{path}: {a.shape}/{a.dtype} vs {b.shape}/{b.dtype}"
        assert np.array_equal(a, b, equal_nan=a.dtype.kind == "f"), path


@pytest.mark.parametrize("mat", mats, ids=[m.stem for m in mats])
def test_mat_equals_h5(mat):
    assert_same(io.load_mat(mat), io.load_h5(PRE / "h5" / (mat.stem + ".h5")))
