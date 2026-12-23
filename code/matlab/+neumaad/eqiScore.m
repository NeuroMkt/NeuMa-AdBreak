function [S, Q] = eqiScore(M, R)
%NEUMAAD.EQISCORE  Score EQI metrics against reference boundaries (0 best ... 3 worst).
%   [S, Q] = neumaad.eqiScore(M, R); M channels x windows x 6 from eqiMetrics.
%   Each value scores 0 within +/-1 SD (or 15.87-84.13 %) of the reference, 1 within 2 SD,
%   2 within 3 SD and 3 beyond. Q summarises (all metrics weighted equally):
%     Q.eqi            mean score over channels, windows and metrics (0-3; lower = better)
%     Q.eqi_channel    per channel (1 x channels)
%     Q.eqi_metric     per metric (1 x 6)
%     Q.pct_windows_good  % of channel-windows whose mean score over metrics is <= 1
S = zeros(size(M), 'uint8');
for c = 1:size(M, 1)
    for m = 1:size(M, 3)
        b = squeeze(R.bounds(c, m, :));
        v = M(c, :, m);
        s = zeros(size(v));
        s(v < b(3) | v > b(5)) = 1;
        s(v < b(2) | v > b(6)) = 2;
        s(v < b(1) | v > b(7)) = 3;
        s(~isfinite(v)) = 3;
        S(c, :, m) = s;
    end
end
Sd = double(S);
Q.eqi = mean(Sd(:));
Q.eqi_channel = squeeze(mean(mean(Sd, 3), 2))';
Q.eqi_metric = squeeze(mean(mean(Sd, 1), 2))';
Q.pct_windows_good = 100 * mean(reshape(mean(Sd, 3) <= 1, 1, []));
end
