"""The self-contained quick-start folder holds exact copies of the release code and config,
the example data of S01 and the bundled XDF readers."""
from pathlib import Path

import re
import sys

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "code" / "python"))
from neumaad.paths import preprocessed_dir, questionnaire_file, xdf_dir  # noqa: E402

Q = ROOT / "NeuMa-AdBreak_quickstart"
PAIRS = [(p, ROOT / "code" / "matlab" / "+neumaad" / p.name) for p in (Q / "matlab" / "+neumaad").glob("*.m")]
PAIRS += [(p, ROOT / "code" / "python" / "neumaad" / p.name) for p in (Q / "python" / "neumaad").glob("*.py")]
PAIRS += [(p, ROOT / "config" / p.name) for p in (Q / "config").iterdir()]
PAIRS += [(Q / "python" / "make_bids.py", ROOT / "code" / "python" / "scripts" / "make_bids.py")]
DATA = [(Q / "data" / "raw" / "S01.xdf", xdf_dir() / "S01.xdf"),
        (Q / "data" / "raw" / "NeuMa-AdBreak_Questionnaire.xlsx", questionnaire_file())]
DATA += [(Q / "data" / "preprocessed" / f"S01_preprocessed.{e}", preprocessed_dir() / e / f"S01_preprocessed.{e}")
         for e in ("h5", "mat")]
PAIRS += [(c, o) for c, o in DATA if o.is_file()]      # the example data, when the full data are present


@pytest.mark.parametrize("copy,orig", PAIRS, ids=[str(c.relative_to(Q)) for c, _ in PAIRS])
def test_copy_identical(copy, orig):
    assert copy.read_bytes() == orig.read_bytes()


def test_folder_complete():
    assert len(list((Q / "matlab" / "+neumaad").glob("*.m"))) == 6
    assert len(list((Q / "python" / "neumaad").glob("*.py"))) == 5
    assert len(list((Q / "config").iterdir())) == 5
    for f in ("load_xdf.m", "load_xdf_innerloop.mexw64", "LICENSE"):
        assert (Q / "matlab" / "external" / "xdf-Matlab" / f).is_file()
    for f in ("__init__.py", "pyxdf.py", "LICENSE"):
        assert (Q / "python" / "pyxdf" / f).is_file()
    assert not list(Q.rglob("local_paths.json")), "the quick-start folder needs no path configuration"
    assert not (Q / "data" / "bids").exists(), "data/bids is produced by make_bids.py, not shipped"


def test_no_absolute_paths():
    for p in list(Q.rglob("*.m")) + list(Q.rglob("*.ipynb")) + [Q / "README.md"]:
        t = p.read_text(encoding="utf-8", errors="ignore")
        assert not re.search(r"[A-Za-z]:[\\/]+Users[\\/]", t) and "C:\\path" not in t and "C:/path" not in t, p
