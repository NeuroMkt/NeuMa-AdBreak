function [y, flags, G] = interpolateET(x, t, fs, maxGap)
%NEUMAAD.INTERPOLATEET  Linear interpolation of short eye-tracking gaps (default <= 150 ms).
%   [y, flags, G] = neumaad.interpolateET(x, t, 120, 0.150); x channels x samples (gaze x/y,
%   pupil), missing samples are NaN. Per channel, a run of n missing samples bounded by valid
%   samples on both sides is linearly interpolated over time if n/fs <= maxGap
%   (n <= 18 at 120 Hz). Longer gaps and gaps at the start/end stay NaN.
%   flags (uint8, same size): 0 = recorded, 1 = interpolated, 2 = missing (not interpolated).
%   G per channel: n_gaps, n_gaps_interpolated, max_gap_s, pct_interpolated, pct_missing.
if nargin < 4, maxGap = 0.150; end
nMax = floor(maxGap * fs + 1e-9);
y = double(x); flags = zeros(size(x), 'uint8');
G = struct('n_gaps', {}, 'n_gaps_interpolated', {}, 'max_gap_s', {}, 'pct_interpolated', {}, 'pct_missing', {});
for c = 1:size(x, 1)
    m = isnan(y(c, :));
    d = diff([false m false]);
    s = find(d == 1); e = find(d == -1) - 1;          % runs s(k)..e(k)
    nInt = 0; maxLen = 0;
    for k = 1:numel(s)
        n = e(k) - s(k) + 1; maxLen = max(maxLen, n);
        if s(k) > 1 && e(k) < numel(m) && n <= nMax
            a = s(k) - 1; b = e(k) + 1;
            y(c, s(k):e(k)) = y(c, a) + (y(c, b) - y(c, a)) * (t(s(k):e(k)) - t(a)) / (t(b) - t(a));
            flags(c, s(k):e(k)) = 1; nInt = nInt + 1;
        else
            flags(c, s(k):e(k)) = 2;
        end
    end
    G(c).n_gaps = numel(s); G(c).n_gaps_interpolated = nInt; G(c).max_gap_s = maxLen / fs;
    G(c).pct_interpolated = 100 * mean(flags(c, :) == 1); G(c).pct_missing = 100 * mean(flags(c, :) == 2);
end
end
