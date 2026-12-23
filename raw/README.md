# NeuMa-AdBreak: raw data

EEG, eye tracking and questionnaire responses of 44 adults who watched a 191-s animated film
(15 frames per second) interrupted, without warning, by a 31.5-s supermarket advertisement
presenting four products. Three versions of the advertisement differed only in the promotion
attached to each product (V1: 15 participants, V2: 15, V3: 14).

This item holds the data as recorded. The pre-processed data are a separate item
(https://doi.org/10.6084/m9.figshare.35464903); the code for loading, segmenting, pre-processing and converting the data to
EEG-BIDS is at [TODO: link]. Please cite the dataset paper [TODO: reference].

## Files

| File | Content |
|---|---|
| `S01.xdf` … `S45.xdf` (44 files; S35 is not part of the dataset) | One recording per participant, in XDF format (Lab Streaming Layer), with three streams on a common clock: EEG, eye tracking and stimulus markers |
| `NeuMa-AdBreak_Questionnaire.xlsx` | Questionnaire answers of all participants, item by item, on their original scales |

## XDF recordings

* **EEG**: DSI-24 dry-electrode headset (Wearable Sensing), 300 Hz, 24 channels: 19 scalp
  channels of the international 10–20 system (Fp1, Fp2, F7, F3, Fz, F4, F8, T3, C3, Cz, C4, T4,
  T5, P3, Pz, P4, T6, O1, O2), the A2 ear-clip channel, three auxiliary inputs (X1–X3, no
  sensors connected) and a trigger channel (TRG, unused). Reference: linked ears (A1/A2).
  Units µV. Unfiltered.
* **Eye tracking**: Tobii Pro Fusion, 120 Hz, 6 channels: gaze x and y of each eye (fraction of
  the screen, 1920 × 1080 px; 0 = left/top) and pupil diameter of each eye (mm). Samples with
  no valid gaze are NaN.
* **Markers**: one marker at the start of the video (`Arxi`, Greek for "start"), one at the
  onset of every video frame (`frame`; 2,871 frames in V1 and V3, 2,873 in V2) and one at the
  end of the video (`telos`, Greek for "end"). The frame markers locate every part of the video
  in the EEG and eye-tracking streams.

The files are copies of the original recordings with the recording date removed from the file
header. The data are otherwise unchanged, except for S01, where two short fragments recorded
long after the session (34 and 51 min later) were removed.

The video consists of: film part 1 (frames 1–1840), the advertisement (intro, products 1–4,
outro) and film part 2. Frame ranges of every part, per advertisement version, are given with
the code (`config/ad_timing.csv`) and in the dataset paper.

## Questionnaire workbook

| Sheet | Content |
|---|---|
| Read Me | Description of the workbook |
| Responses | One row per participant: ID, advertisement version, demographics, shopping profile, evaluation of the film and of the advertisement, product recall and the questions about each product |
| Product Ground Truth | Products, prices and offers shown in each version of the advertisement |
| Codebook | English wording and coding of every column |
| Scoring | How the composite scores are computed |

Composite scores are not in the workbook; they are computed by the provided code and included
in the pre-processed files.

## Licence

CC BY 4.0.
