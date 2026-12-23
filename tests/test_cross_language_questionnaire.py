"""MATLAB (neumaad.buildSubjects) and Python (build_subjects) structures are identical.
Requires tests/matlab_questionnaire.mat from tests/export_matlab_questionnaire.m
(run by tests/run_all_tests.m)."""
import sys
from pathlib import Path

import numpy as np
import pytest
import scipy.io as sio

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "code" / "python"))
from neumaad import questionnaire as q  # noqa: E402
from neumaad.paths import questionnaire_file  # noqa: E402

MAT = ROOT / "tests" / "matlab_questionnaire.mat"


def _flatten(d, pre=""):
    for k, v in d.items():
        if isinstance(v, dict):
            yield from _flatten(v, f"{pre}{k}.")
        else:
            yield f"{pre}{k}", v


def _mat_to_dict(o):
    if isinstance(o, sio.matlab.mat_struct):
        return {f: _mat_to_dict(getattr(o, f)) for f in o._fieldnames}
    if isinstance(o, np.ndarray) and o.dtype.kind in "OU" and o.size <= 1:
        return "" if o.size == 0 else _mat_to_dict(o.item())
    return o


@pytest.mark.skipif(not MAT.exists(), reason="run tests/run_all_tests.m (MATLAB) first")
def test_matlab_python_subjects_identical():
    py = q.subjects_from_raw(questionnaire_file())
    m = sio.loadmat(MAT, squeeze_me=True, struct_as_record=False)["Subjects"]
    ml = _mat_to_dict(m)
    assert set(ml) == set(py)
    n = 0
    for sid in py:
        a, b = dict(_flatten(py[sid])), dict(_flatten(ml[sid]))
        assert set(a) == set(b), sid
        for k in a:
            x, y = a[k], b[k]
            if isinstance(x, float):
                assert (np.isnan(x) and np.isnan(float(y))) or x == float(y), (sid, k, x, y)
            else:
                assert str(x) == str(y), (sid, k, x, y)
            n += 1
    print(f"\n{n} values identical")
