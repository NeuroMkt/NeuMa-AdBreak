# Advertisement timing (config/ad_timing.csv)

* The stimulus is a 15 fps video. Psychtoolbox sent one LSL marker per displayed frame
  (`frame`), preceded by a start marker (`Arxi`) and followed by an end marker (`telos`).
  Hence **marker index = frame number + 1** (1-based; marker 1 is `Arxi`).
* V1 and V3 recordings contain 2,871 frame markers; **V2 recordings contain 2,873**. The
  segment boundaries are therefore given per video layout (column `versions`: `V1 V3` or
  `V2`; column `n_frames_video`: 2,871 or 2,873). `neumaad.segmentBounds` (MATLAB) and
  `xdf.segment_bounds` (Python) select the rows whose `n_frames_video` equals the number of
  frame markers in the recording.
* Frames (number of frames) per layout:

  | segment | V1, V3 | V2 |
  |---|---|---|
  | film_part1 | 1–1840 (1840) | 1–1840 (1840) |
  | ad | 1841–2312 (472) | 1841–2315 (475) |
  | ad_intro | 1841–1896 (56) | 1841–1898 (58) |
  | product1 | 1897–1987 (91) | 1899–1989 (91) |
  | product2 | 1988–2087 (100) | 1990–2090 (101) |
  | product3 | 2088–2181 (94) | 2091–2184 (94) |
  | product4 | 2182–2272 (91) | 2185–2275 (91) |
  | ad_outro | 2273–2312 (40) | 2276–2315 (40) |
  | film_part2 | 2313–2871 (559) | 2316–2873 (558) |

  The V2 advertisement is 3 frames (200 ms) longer (intro +2 frames, product 2 +1 frame) and
  film part 2 is 1 frame shorter. Product durations are identical across versions except
  product 2 (100 vs 101 frames). The V2 boundaries were provided by the authors; the
  stimulus video files are not part of the release.
* A segment spans from the onset of `frame_start` (time stamp of its marker) to the onset
  of frame `frame_end + 1` (exclusive), i.e. it includes the full display time of the
  last frame. Sample ranges are: first sample with t >= onset(frame_start) up to the
  last sample with t < onset(frame_end + 1).
* `t_start_s`/`t_end_s` are nominal times from the first frame, (frame - 1)/15; the
  actual times come from the marker time stamps of each recording.
* Product order in the advertisement is fixed across versions (Product1 Dettol,
  Product2 Fairy, Product3 Nestle Fitness, Product4 Sithon Honey); only the offer type
  and the displayed price differ (config/ad_products.csv). For -50% offers `price_eur`
  is the discounted price shown on screen; the regular price is given where known.
* V1/V3 boundaries are those of the original NeuroMkt analysis script (which used marker
  indices; the 1-frame offset of that script is corrected here), with the product 1/2 cut
  at frame 1987/1988 as set by the authors (8 Dec 2026).
