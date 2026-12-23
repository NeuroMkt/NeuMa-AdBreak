function B = segmentBounds(rec, T)
%NEUMAAD.SEGMENTBOUNDS  Onset/offset and 1-based inclusive sample ranges per segment.
%   A segment runs from the onset of frame_start to the onset of frame_end+1 (the
%   'telos' marker after the last frame); EEG/ET ranges hold the samples with
%   onset <= t < offset.  Same samples as the Python segment_bounds (there 0-based,
%   half-open: start_py = start - 1, stop_py = end).
%   The segment layout is chosen by the number of frame markers (V1/V3: 2,871; V2: 2,873).
if nargin < 2, T = neumaad.readAdTiming(); end
ft = rec.markers.frame_times; nf = numel(ft);
if ismember('n_frames_video', T.Properties.VariableNames)   % per-version layout (V1/V3 vs V2)
    T = T(T.n_frames_video == nf, :);
    if isempty(T), error('neumaad:segmentBounds', 'No segment layout for a video of %d frames.', nf); end
end
n = height(T);
B = table(T.segment, zeros(n,1), zeros(n,1), zeros(n,1), zeros(n,1), zeros(n,1), ...
    'VariableNames', {'segment', 'frame_start', 'frame_end', 'onset', 'offset', 'duration'});
for key = {'eeg', 'et'}
    if isfield(rec, key{1})
        B.([key{1} '_start']) = zeros(n,1); B.([key{1} '_end']) = zeros(n,1); B.([key{1} '_coverage']) = zeros(n,1);
    end
end
for i = 1:n
    f0 = T.frame_start(i);
    if T.frame_end(i) == "end", f1 = nf; else, f1 = str2double(T.frame_end(i)); end
    onset = ft(f0);
    if f1 < nf, offset = ft(f1 + 1); else, offset = rec.markers.end_time; end
    B.frame_start(i) = f0; B.frame_end(i) = f1;
    B.onset(i) = onset; B.offset(i) = offset; B.duration(i) = offset - onset;
    for key = {'eeg', 'et'}
        k = key{1};
        if ~isfield(rec, k), continue; end
        t = rec.(k).times;
        a = find(t >= onset, 1, 'first'); if isempty(a), a = numel(t) + 1; end
        b = find(t < offset, 1, 'last');  if isempty(b), b = 0; end
        B.([k '_start'])(i) = a; B.([k '_end'])(i) = b;
        expected = (offset - onset) * rec.(k).fs;
        B.([k '_coverage'])(i) = round(max(b - a + 1, 0) / expected, 4);
    end
end
end
