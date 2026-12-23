function S = segmentStruct(B)
%NEUMAAD.SEGMENTSTRUCT  Segment table (neumaad.segmentBounds) -> Segments field of the pre-processed files.
%   S.<segment>.eeg = [first last] EEG sample, S.<segment>.et = [first last] eye-tracking sample
%   (1-based, inclusive), segments in video order: film_part1, ad, ad_intro, product1-4,
%   ad_outro, film_part2. Example: data.EEG.data(:, S.ad.eeg(1):S.ad.eeg(2)).
S = struct();
for k = 1:height(B)
    S.(char(B.segment(k))) = struct('eeg', double([B.eeg_start(k) B.eeg_end(k)]), ...
        'et', double([B.et_start(k) B.et_end(k)]));
end
end
