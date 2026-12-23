# NeuMa-AdBreak — EEG and eye tracking during viewing of a video advertisement (BIDS)

44 adults (sub-S01 … sub-S45; S35 is not used) watched a 191-s animated film (15 fps) that
contained a 31.5-s supermarket advertisement with four products (Dettol, Fairy, Nestlé
Fitness, Sithon Honey). Three advertisement versions (V1–V3, 15/15/14 participants; see
`participants.tsv`) differ only in the offer type (-50 %, 1+1, "Only") and displayed price of
each product (`stimuli/ad_products.tsv`).

* **EEG** — Wearable Sensing DSI-24, dry electrodes, 300 Hz, 19 scalp channels (10-20) plus
  A2, X1–X3 and TRG (MISC), referenced to the average of the ear clips (A1/2 + A2/2).
  BrainVision files, raw (unfiltered) data in µV.
* **Eye tracking** — Tobii Pro Fusion, 120 Hz, gaze on screen (normalised coordinates) and
  pupil diameter (mm) for each eye: `*_recording-eye1_physio.tsv.gz` (left) and
  `*_recording-eye2_physio.tsv.gz` (right). Time stamps are on the EEG time axis (seconds
  from the first EEG sample); missing samples are `n/a`; no interpolation.
* **Events** — `video_start`/`video_end` markers and the segments film_part1, ad, ad_intro,
  product1–4, ad_outro, film_part2 (`stimuli/ad_timing.tsv`). Onsets are sample-accurate
  (derived from one LSL marker per video frame). The three advertisement versions differ
  slightly in length (V2 is 2 frames longer); `stimuli/ad_timing.tsv` gives the frames of each
  segment per version.
* **Synchronisation** — all streams were recorded with Lab Streaming Layer (LabRecorder);
  the original XDF files (header-anonymised) are distributed with the code release.
* **phenotype/** — composite questionnaire scores (1–10 scale) and product recall answers;
  item-level answers are in the questionnaire workbooks of the release.

Pre-processed data (.mat/.h5), code (MATLAB and Python) and quality metrics are provided
with the code release.
