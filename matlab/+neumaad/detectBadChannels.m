function B = detectBadChannels(xr, xf, fs, labels)
%NEUMAAD.DETECTBADCHANNELS  Flag flat or noisy scalp channels before ASR.
%   B = neumaad.detectBadChannels(xr, xf, fs, labels)
%   xr : raw scalp EEG (channels x samples, uV); xf : the same after the 0.5-45 Hz filter.
%   A channel is bad if any of these holds (whole recording):
%     flat      : a run of >= 5 s with sample-to-sample change < 1e-6 uV (raw data)
%     amplitude : robust z of log(robust SD) of xf > 3 (relative to the other channels)
%     correlation: mean |r| with its 3 best-correlated channels < 0.2 (xf)
%     line noise: robust z of log(median line-noise ratio) > 3, ratio = mean 49-51 Hz amplitude /
%                 mean 1-50 Hz amplitude in 1-s windows (EQI metrics 2 and 1; mean removal +
%                 0.5 Hz high-pass only)
%   robust z = (v - median(v)) / (1.4826 * MAD(v)).
nc = size(xr, 1);
flat = false(1, nc);
for c = 1:nc
    q = [false, abs(diff(xr(c, :))) < 1e-6, false]; dq = diff(q);
    flat(c) = any((find(dq == -1) - find(dq == 1)) >= 5 * fs);
end
rz = @(v) (v - median(v)) / (1.4826 * mad(v, 1));
zAmp = rz(log(1.4826 * mad(xf', 1)));
cc = abs(corr(xf')); cc(1:nc + 1:end) = NaN;
cs = sort(cc, 2, 'descend', 'MissingPlacement', 'last');
corr3 = mean(cs(:, 1:3), 2)';
M = neumaad.eqiMetrics(neumaad.filterEEG(xr, fs, [0.5 Inf]), fs);
zLine = rz(log(median(M(:, :, 2), 2)' ./ median(M(:, :, 1), 2)'));
mask = flat | zAmp > 3 | corr3 < 0.2 | zLine > 3;
B = struct('channels', strjoin(labels(mask), ' '), 'mask', double(mask), 'flat', double(flat), ...
    'amp_robust_z', zAmp, 'corr_top3', corr3, 'line_noise_z', zLine, ...
    'criteria', 'flat >= 5 s; robust z of log amplitude > 3; mean |r| with 3 best-correlated channels < 0.2; robust z of log line-noise ratio > 3');
end
