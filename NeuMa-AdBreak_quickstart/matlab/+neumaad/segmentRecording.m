function seg = segmentRecording(rec, T)
%NEUMAAD.SEGMENTRECORDING  Cut EEG and eye-tracking data into the ad/film segments.
%   seg.(segment).eeg, .eeg_times, .et, .et_times
if nargin < 2, T = neumaad.readAdTiming(); end
B = neumaad.segmentBounds(rec, T);
seg = struct();
for i = 1:height(B)
    s = struct();
    for key = {'eeg', 'et'}
        k = key{1};
        if ~isfield(rec, k), continue; end
        idx = B.([k '_start'])(i):B.([k '_end'])(i);
        s.(k) = rec.(k).data(:, idx);
        s.([k '_times']) = rec.(k).times(idx);
    end
    seg.(char(B.segment(i))) = s;
end
end
