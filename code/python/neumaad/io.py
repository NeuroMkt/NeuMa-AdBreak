"""Read/write the pre-processed per-participant files (.mat and .h5, same hierarchy).

Both formats hold one nested structure ('data' in the .mat file, the root group in .h5):
SubjectID, AdVersion, EEG{data, times, fs, ...}, ET{data, flags, times, ...},
Markers, Segments, Questionnaire, Processing.
Arrays keep the MATLAB orientation (channels x samples) in both files when read from
Python. Segments.<name>.eeg and .et hold [first, last] sample, 1-based inclusive.
"""
from __future__ import annotations

from pathlib import Path

import h5py
import numpy as np
import scipy.io as sio


def _from_mat(o):
    if isinstance(o, sio.matlab.mat_struct):
        return {f: _from_mat(getattr(o, f)) for f in o._fieldnames}
    if isinstance(o, np.ndarray):
        if o.dtype.kind == "O":       # cell array
            return [_from_mat(v) for v in o.ravel().tolist()]
        if o.dtype.kind == "U":
            return str(o.item()) if o.size == 1 else ("" if o.size == 0 else [str(v) for v in o.ravel()])
        return o
    if isinstance(o, str):
        return o
    return o


def load_mat(path) -> dict:
    m = sio.loadmat(path, squeeze_me=True, struct_as_record=False, chars_as_strings=True, mat_dtype=True)
    return _from_mat(m["data"])


def _write(g, key, v):
    if isinstance(v, dict):
        sub = g.create_group(key, track_order=True)
        for k, x in v.items():
            _write(sub, k, x)
    elif isinstance(v, str):
        g.create_dataset(key, data=v, dtype=h5py.string_dtype("utf-8"))
    elif isinstance(v, list):   # list of strings (cellstr)
        g.create_dataset(key, data=np.array(v, dtype=object), dtype=h5py.string_dtype("utf-8"))
        g[key].attrs["matlab_class"] = "cellstr"
    else:
        a = np.asarray(v)
        kw = {"compression": "gzip", "compression_opts": 4, "shuffle": True} if a.size > 1000 else {}
        g.create_dataset(key, data=a, **kw)


def write_h5(d: dict, path) -> None:
    with h5py.File(path, "w", track_order=True) as f:
        f.attrs["format"] = "NeuMa-AdBreak pre-processed data; same hierarchy as the .mat file (variable 'data')"
        for k, v in d.items():
            _write(f, k, v)


def _read(o):
    if isinstance(o, h5py.Group):
        return {k: _read(o[k]) for k in o.keys()}
    v = o[()]
    if o.attrs.get("matlab_class") == "cellstr":
        return [x.decode("utf-8") if isinstance(x, bytes) else str(x) for x in np.atleast_1d(v)]
    if isinstance(v, bytes):
        return v.decode("utf-8")
    return v


def load_h5(path) -> dict:
    with h5py.File(path, "r") as f:
        # keep the order of the .mat file (h5py lists keys alphabetically)
        return {k: _read(f[k]) for k in f.keys()}


def load_preprocessed(path) -> dict:
    """Load Sxx_preprocessed.mat or Sxx_preprocessed.h5 into the same nested dict."""
    path = Path(path)
    return load_h5(path) if path.suffix in (".h5", ".hdf5") else load_mat(path)


def segment_slice(d: dict, segment: str, modality: str = "eeg") -> slice:
    """Python slice for a segment (converts the stored 1-based inclusive indices)."""
    a, b = (int(v) for v in np.ravel(d["Segments"][segment][modality]))
    return slice(a - 1, b)
