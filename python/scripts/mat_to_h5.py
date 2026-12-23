"""Write the HDF5 copy of every pre-processed .mat file (identical hierarchy and values)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from neumaad import io  # noqa: E402
from neumaad.paths import data_dir  # noqa: E402

src = data_dir() / "derivatives" / "preprocessed" / "mat"
dst = data_dir() / "derivatives" / "preprocessed" / "h5"
dst.mkdir(parents=True, exist_ok=True)
for f in sorted(src.glob("*_preprocessed.mat")):
    io.write_h5(io.load_mat(f), dst / (f.stem + ".h5"))
    print(f.stem)
