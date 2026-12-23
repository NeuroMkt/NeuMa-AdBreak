function [S, Q] = eqiScoreZ(M, R, sel)
%NEUMAAD.EQISCOREZ  EQI scoring as Fickling et al. (2019).
%   [S, Q] = neumaad.eqiScoreZ(M, R)  or  (M, R, windowSelection)
%   Each metric of each window is scored by its distance from the normative mean in SD:
%   |z| < 1 -> 0, 1-2 -> 1, 2-3 -> 2, >= 3 -> 3 (non-finite -> 3). S is channels x windows x 6.
%   Summary (all metrics weighted equally):
%     Q.total_mean     mean over windows and channels of the total score (sum of the 6 metric
%                      scores, 0-18; lower = better)
%     Q.pct_clean      % of channel-windows whose total score is < 3 (the paper's "clean")
%     Q.metric_mean    mean score per metric (1 x 6, 0-3)
%     Q.total_channel, Q.pct_clean_channel  per channel (1 x channels)
%     Q.pct_excellent, Q.pct_good, Q.pct_poor, Q.pct_bad  rating of each channel-window by its
%                      mean metric score rounded to the nearest score level (excellent < 0.5,
%                      good 0.5-1.5, poor 1.5-2.5, bad >= 2.5), the four-level rating used in
%                      the NeuMa dataset paper; Q.pct_good_or_better = excellent + good
if nargin >= 3 && ~isempty(sel), M = M(:, sel, :); end
z = abs((double(M) - permute(R.mean, [1 3 2])) ./ permute(R.sd, [1 3 2]));
S = zeros(size(z), 'uint8');
S(z >= 1) = 1; S(z >= 2) = 2; S(z >= 3 | ~isfinite(z)) = 3;
T = sum(double(S), 3);                                   % channels x windows, 0-18
Q.total_mean = mean(T(:));
Q.pct_clean = 100 * mean(T(:) < 3);
Q.metric_mean = squeeze(mean(mean(double(S), 1), 2))';
Q.total_channel = mean(T, 2)';
Q.pct_clean_channel = 100 * mean(T < 3, 2)';
mS = T(:) / size(S, 3);
Q.pct_excellent = 100 * mean(mS < 0.5); Q.pct_good = 100 * mean(mS >= 0.5 & mS < 1.5);
Q.pct_poor = 100 * mean(mS >= 1.5 & mS < 2.5); Q.pct_bad = 100 * mean(mS >= 2.5);
Q.pct_good_or_better = Q.pct_excellent + Q.pct_good;
end
