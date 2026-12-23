function R = eqiReference(Mref, alpha)
%NEUMAAD.EQIREFERENCE  Scoring boundaries of the EQI from reference windows.
%   R = neumaad.eqiReference(Mref)  with Mref channels x windows x 6.
%   For each channel and metric: if the reference values pass a Lilliefors normality test
%   (alpha 0.05), boundaries are mean + [-3 -2 -1 0 1 2 3]*SD; otherwise the empirical
%   percentiles 0.13, 2.28, 15.87, 50, 84.13, 97.72, 99.87 % are used (distribution-free
%   equivalents of mean +/- 1, 2, 3 SD). R.bounds is channels x 6 x 7; R.normal flags.
if nargin < 2, alpha = 0.05; end
[nc, ~, nm] = size(Mref);
R.bounds = nan(nc, nm, 7); R.normal = false(nc, nm);
pct = [0.13 2.28 15.87 50 84.13 97.72 99.87];
for c = 1:nc
    for m = 1:nm
        v = squeeze(Mref(c, :, m)); v = v(isfinite(v));
        isNormal = false;
        if numel(v) >= 4 && std(v) > 0
            warning('off', 'stats:lillietest:OutOfRangePLow'); warning('off', 'stats:lillietest:OutOfRangePHigh');
            isNormal = ~lillietest(v, 'Alpha', alpha);
        end
        if isNormal
            R.bounds(c, m, :) = mean(v) + (-3:3) * std(v);
        else
            R.bounds(c, m, :) = prctile(v, pct);
        end
        R.normal(c, m) = isNormal;
    end
end
R.metrics = {'amplitude_1_50Hz', 'line_noise', 'rms', 'max_gradient', 'zero_crossing_rate', 'kurtosis'};
end
