# NeuMa-AdBreak — code

Code for the **NeuMa-AdBreak** dataset: EEG and eye tracking of 44 supermarket customers who
watched an animated short film that was interrupted, without warning, by a half-minute
supermarket advertisement (three versions differing only in the promotion attached to each
product), together with their questionnaire responses.

- EEG: Wearable Sensing DSI-24, 300 Hz, 19 dry scalp sensors (reference: linked ear clips A1/A2)
- Eye tracking: Tobii Pro Fusion, 120 Hz, gaze and pupil diameter of both eyes
- Stimulus markers: one Lab Streaming Layer marker per video frame (15 fps), all streams recorded
  together with LabRecorder into one XDF file per participant

The data are on figshare:

| Item | DOI |
|---|---|
| NeuMa-AdBreak Dataset (Raw) | https://doi.org/10.6084/m9.figshare.35464663 |
| NeuMa-AdBreak Dataset (PreProcessed) | https://doi.org/10.6084/m9.figshare.35464903 |

Dataset paper: [TODO: reference]

## What is here

```
NeuMa-AdBreak/
├── NeuMa-AdBreak_quickstart/   self-contained examples with participant S01 (start here)
├── code/
│   ├── matlab/+neumaad/        MATLAB functions: loading, segmentation, questionnaire scoring,
│   │                           pre-processing, EEG Quality Index (EQI)
│   ├── matlab/scripts/         run_preprocessing.m, run_quality.m
│   ├── matlab/external/        xdf-Matlab (XDF reader, BSD-2 licence)
│   ├── python/neumaad/         Python package: loading, segmentation, questionnaire scoring, .mat/.h5 I/O
│   └── python/scripts/         make_bids.py, mat_to_h5.py, quality_figures.py
├── config/                     segment timing per version, products and offers, scoring rules,
│                               BIDS codebook, local toolbox paths (local_paths.json)
├── tests/                      reproduction and MATLAB-vs-Python tests
├── data/                       put the downloaded data here (see below)
└── requirements.txt            Python packages
```

| Task | MATLAB | Python |
|---|---|---|
| Load the raw XDF files and identify the streams | `neumaad.readRecording` | `neumaad.xdf.load_recording` |
| Cut a recording into the parts of the video (film, advertisement, intro, products 1–4, outro) using the frame markers | `neumaad.segmentRecording`, `neumaad.segmentBounds` | `neumaad.xdf.segment`, `neumaad.xdf.segment_bounds` |
| Compute the composite questionnaire scores from the item-level answers | `neumaad.computeProcessed`, `neumaad.buildSubjects` | `neumaad.questionnaire.compute_processed`, `subjects_from_raw` |
| Reproduce the pre-processed files from the raw data | `code/matlab/scripts/run_preprocessing.m` | `code/python/scripts/mat_to_h5.py` (HDF5 copies) |
| Load the pre-processed .mat / .h5 files | `neumaad.readPreprocessed` | `neumaad.io.load_preprocessed` |
| Compute the quality metrics (EQI, ASR, eye-tracking validity, synchronisation) | `code/matlab/scripts/run_quality.m` | `code/python/scripts/quality_figures.py` (figures) |
| Convert the raw data to EEG-BIDS (eye tracking as BIDS physiological recordings) | – | `code/python/scripts/make_bids.py` |

## Quick start (no set-up)

`NeuMa-AdBreak_quickstart/` contains the data of participant S01 and everything needed to load
them. Open an example and run it:

- MATLAB: `NeuMa-AdBreak_quickstart/matlab/quickstart_raw.mlx` and `quickstart_preprocessed.mlx`
- Python: `NeuMa-AdBreak_quickstart/python/quickstart_raw.ipynb` and `quickstart_preprocessed.ipynb`

See `NeuMa-AdBreak_quickstart/README.md`.

## Using the full dataset

1. Download the repository (Code → Download ZIP, or `git clone https://github.com/NeuroMkt/NeuMa-AdBreak`).
2. Download both figshare items and unpack them into `data/`:

   ```
   data/
   ├── raw/            contents of "NeuMa-AdBreak Dataset (Raw)":
   │                   S01.xdf … S45.xdf, NeuMa-AdBreak_Questionnaire.xlsx
   └── preprocessed/   contents of "NeuMa-AdBreak Dataset (PreProcessed)":
                       mat/, h5/, quality_summary.csv, eqi_channels.csv, preprocessing_log.csv
   ```
   The stimulus videos and READMEs that come with the downloads can stay where they are.

3. **MATLAB** (R2022a or later):
   ```matlab
   cd NeuMa-AdBreak                       % the repository folder
   addpath('code/matlab'); neumaad.setup();
   P    = neumaad.dataPaths();             % locations of the data
   rec  = neumaad.readRecording(fullfile(P.xdf, 'S01.xdf'));     % raw streams
   seg  = neumaad.segmentRecording(rec);                           % seg.product1.eeg, seg.ad.et, ...
   data = neumaad.readPreprocessed(fullfile(P.preprocessed, 'h5', 'S01_preprocessed.h5'));
   Q    = neumaad.computeProcessed(P.questionnaire);               % composite scores, all participants
   ```
   **Python** (3.10 or later; `pip install -r requirements.txt`):
   ```python
   import sys; sys.path.insert(0, 'code/python')       # run from the repository folder
   from neumaad import xdf, io, questionnaire as q
   from neumaad.paths import xdf_dir, preprocessed_dir, questionnaire_file
   rec  = xdf.load_recording(xdf_dir() / 'S01.xdf')
   seg  = xdf.segment(rec)                              # seg['product1']['eeg'], ...
   data = io.load_preprocessed(preprocessed_dir() / 'h5' / 'S01_preprocessed.h5')
   subj = q.subjects_from_raw(questionnaire_file())    # composite scores per participant
   ```
   Sample indices: the stored `Segments.<name>.eeg` / `.et` are [first last] samples, 1-based and
   inclusive (MATLAB); the Python functions return 0-based half-open ranges
   (`io.segment_slice` converts).

## Reproducing the pre-processing and the quality assessment

Needs, in addition, [clean_rawdata 2.0](https://github.com/sccn/clean_rawdata) (Artifact Subspace
Reconstruction) and the MATLAB Signal Processing and Statistics and Machine Learning Toolboxes.
Write the clean_rawdata folder into `config/local_paths.json` (forward slashes, e.g.
`"C:/toolboxes/clean_rawdata"`). Then, from the repository folder:

```matlab
run('code/matlab/scripts/run_preprocessing.m')   % data/reproduced/mat/*.mat, preprocessing_log.csv
                                                 % (set onlySubjects = {'S01'} first for a subset)
run('code/matlab/scripts/run_quality.m')         % quality/quality_summary.csv, eqi_channels.csv
```
```
python code/python/scripts/mat_to_h5.py          # data/reproduced/h5/*.h5
python code/python/scripts/quality_figures.py    # quality/figures/*.png
```

The pipeline writes to `data/reproduced/` and `quality/`, so the downloaded files are never
overwritten and can be compared with the reproduced ones. `run_quality.m` uses the filtered-only
EEG that `run_preprocessing.m` saves in `work/filtered/`, so run the pre-processing first.

Pre-processing in brief (details in the dataset paper and in `neumaad.preprocessSubject`):
EEG 0.5–45 Hz zero-phase FIR filtering; flat or noisy channels flagged; ASR (k = 20) on the good
channels; flagged channels replaced by spherical-spline interpolation; units µV, reference: linked
ear clips. Eye tracking: gaps of up to 150 ms linearly interpolated, longer gaps left missing,
with a per-sample flag (0 recorded, 1 interpolated, 2 missing).

## Converting to EEG-BIDS

```
python code/python/scripts/make_bids.py          # data/bids/
```
Converts every recording in `data/raw` to EEG-BIDS: EEG as BrainVision files, eye tracking as
BIDS physiological recordings, the frame markers as events, the questionnaire as phenotype files.

## Segments

Frame numbers of the 15-fps video (`config/ad_timing.csv`). Versions 1 and 3 have 2,871 frames,
version 2 has 2,873; the layout is chosen automatically from the number of frame markers.

| Segment | V1, V3 | V2 |
|---|---|---|
| film_part1 | 1–1840 | 1–1840 |
| ad (whole advertisement) | 1841–2312 | 1841–2315 |
| ad_intro | 1841–1896 | 1841–1898 |
| product1 (Dettol) | 1897–1987 | 1899–1989 |
| product2 (Fairy) | 1988–2087 | 1990–2090 |
| product3 (Nestlé Fitness) | 2088–2181 | 2091–2184 |
| product4 (Sithon honey) | 2182–2272 | 2185–2275 |
| ad_outro | 2273–2312 | 2276–2315 |
| film_part2 | 2313–2871 | 2316–2873 |

## Tests

With the data in `data/` (step 2 above), from the repository folder:
```
matlab -batch "run('tests/run_all_tests.m')"
python -m pytest tests
```
They check that MATLAB and Python give identical questionnaire scores and segments for all
participants, that the .mat and .h5 files are identical, the segment layouts, and that the
quick-start folder holds exact copies of the code and data. Tests whose data are missing are skipped.

## Licence

Code: MIT (see `LICENSE`). Bundled readers: xdf-Matlab and pyxdf, BSD-2 (licences in their folders).
Data (figshare): CC BY 4.0.
