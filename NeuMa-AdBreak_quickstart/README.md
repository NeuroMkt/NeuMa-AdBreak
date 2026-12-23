# NeuMa-AdBreak quick start

A self-contained folder that shows how to load and use the data, with participant S01 as the
example, and how to convert the raw data to EEG-BIDS. Everything is included: the example data,
the functions, the configuration tables and the readers for the raw XDF files. All paths are relative to this folder, so nothing needs to be
set up: unpack the folder anywhere and run an example.

## Contents

```
NeuMa-AdBreak_quickstart/
├── data/
│   ├── raw/                    S01.xdf (EEG, eye tracking, stimulus markers)
│   │                           NeuMa-AdBreak_Questionnaire.xlsx (answers of all participants)
│   └── preprocessed/           S01_preprocessed.h5 and S01_preprocessed.mat (same content)
├── config/
│   ├── ad_timing.csv                       frame ranges of the parts of the video, per version
│   ├── ad_products.csv                     products, offers and prices, per version
│   ├── questionnaire_scoring.json          scoring rules of the questionnaire scores
│   ├── questionnaire_bids_codebook.csv     descriptions of the questionnaire variables (BIDS)
│   └── bids_README.md                      README written into the BIDS dataset
├── matlab/
│   ├── quickstart_raw.mlx                  example with the raw data (plain copy: .m)
│   ├── quickstart_preprocessed.mlx         example with the pre-processed data (plain copy: .m)
│   ├── +neumaad/                           functions used by the examples
│   └── external/xdf-Matlab/                XDF reader for MATLAB (BSD-2 licence)
└── python/
    ├── quickstart_raw.ipynb                example with the raw data
    ├── quickstart_preprocessed.ipynb       example with the pre-processed data
    ├── make_bids.py                        converts the raw data to EEG-BIDS
    ├── neumaad/                            functions used by the examples and make_bids.py
    ├── pyxdf/                              XDF reader for Python (BSD-2 licence)
    └── requirements.txt
```

## How to run

**MATLAB** (R2022a or later, no toolboxes needed)
1. In MATLAB, open `matlab/quickstart_raw.mlx` or `matlab/quickstart_preprocessed.mlx`.
2. Click **Run**.

**Python** (3.10 or later)
1. Once, install the common packages: open a terminal in the `python` folder and run
   `pip install -r requirements.txt`.
2. Start Jupyter in the `python` folder (`jupyter lab`) and open
   `quickstart_raw.ipynb` or `quickstart_preprocessed.ipynb`.
3. Run all cells. The notebooks must be opened from the `python` folder.

## What the examples show

**Raw data** (`quickstart_raw`)
1. Load the recording of S01: EEG (300 Hz), eye tracking (120 Hz) and the onset of every video frame.
2. List the parts of the video (film part 1, advertisement, intro, products 1–4, outro, film part 2) with their frames and samples.
3. Cut the recording into these parts and plot the EEG during the advertisement.
4. Plot the gaze during product 2.
5. Read the questionnaire answers of S01.

**Pre-processed data** (`quickstart_preprocessed`)
1. Load the pre-processed file of S01.
2. Take the EEG of the advertisement and list the interpolated channels.
3. Take the eye tracking of product 2 with its quality flags (0 recorded, 1 interpolated, 2 missing).
4. Find which video frame was on screen at any sample.
5. Show the questionnaire scores, the advertised products and the pre-processing record.
6. Follow one product from start to finish (product 3): when it was on screen (time and video
   frames), its EEG and eye-tracking samples, plots of the EEG of all channels, the gaze and the
   pupil while it was shown, and the participant's questionnaire answers about it next to what
   was actually shown.

## Converting the raw data to EEG-BIDS

`python/make_bids.py` converts every XDF file in `data/raw` to an EEG-BIDS dataset in
`data/bids` (with S01 only, a one-participant dataset; with all participants, the full one).

1. Once, install the packages (this includes MNE and MNE-BIDS): `pip install -r requirements.txt`
   in the `python` folder.
2. In the `python` folder, run `python make_bids.py`. It takes about 10 s per participant.

The BIDS dataset contains:
* **EEG**: all 24 channels as recorded (19 scalp channels as EEG; A2, X1–X3 and TRG as
  miscellaneous), unfiltered, in BrainVision format.
* **Eye tracking**: one file per eye (BIDS eye-tracking extension, `physio`), with gaze x/y and
  pupil size on the EEG time axis, as recorded (no interpolation).
* **Events**: start and end of the video and every part of it (film, advertisement, intro,
  products 1–4, outro), with sample-accurate onsets.
* **participants.tsv**: age, sex, handedness, education and advertisement version.
* **phenotype/**: the questionnaire scores; **stimuli/**: segment frames and products per version.

`data/bids` is replaced every time the script runs.

## Using other participants

Download the full dataset and put the files of other participants in the same folders:
`Sxx.xdf` in `data/raw`, `Sxx_preprocessed.h5` (or `.mat`) in `data/preprocessed`. Then
replace `S01` in the example with their code (S01–S45; S35 is not part of the dataset). The
questionnaire workbook in `data/raw` already contains all participants. `make_bids.py`
converts all XDF files it finds in `data/raw`.

## Good to know

* **Versions of the advertisement.** The video exists in three versions (V1, V2, V3) whose
  parts differ by a few frames. `config/ad_timing.csv` holds the frames of each version; the
  version is recognised automatically from the number of video frames in the recording.
* **Sample ranges.** The pre-processed files store each part as `[first last]` sample,
  counted from 1 and including the last sample (as in MATLAB). In Python, use
  `io.segment_slice` to turn them into Python ranges.
* **Times.** In the pre-processed files, times are in seconds from the onset of the first
  video frame. In the raw files, times are on the recording clock; the examples subtract the
  onset of the first frame.
* **Licences.** The XDF readers are included unchanged under their own BSD-2 licence
  (`LICENSE` in their folders): xdf-Matlab (https://github.com/xdf-modules/xdf-Matlab) and
  pyxdf 1.18.0 (https://github.com/xdf-modules/pyxdf). MNE and MNE-BIDS, used by
  `make_bids.py`, are installed with pip.
