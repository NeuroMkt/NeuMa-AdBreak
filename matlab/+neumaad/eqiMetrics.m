function M = eqiMetrics(x, fs, lineFreq)
%NEUMAAD.EQIMETRICS  The six EEG Quality Index metrics per channel and 1-s window.
%   M = neumaad.eqiMetrics(x, fs, 50) -> channels x windows x 6, x channels x samples (uV).
%   Implementation of the EQI of Fickling et al. (2019, IEEE IEMCON, "Good data? The EEG
%   Quality Index for automated assessment of signal quality"), following the published
%   description of its metrics (as detailed in Tang 2025, UC Irvine MSc thesis):
%     1 mean single-sided amplitude spectrum, 1-50 Hz      (|FFT|/N, x2 except DC/Nyquist)
%     2 line noise: mean single-sided amplitude, lineFreq +/- 1 Hz (50 Hz mains here)
%     3 RMS amplitude
%     4 maximum gradient, max |x(n) - x(n-1)|
%     5 zero-crossing rate, sum |sgn(x(n)) - sgn(x(n-1))| / (N - 1)
%     6 kurtosis (non-excess, biased)
%   Windows are consecutive, non-overlapping and 1 s long (incomplete last window dropped).
if nargin < 3, lineFreq = 50; end
N = round(fs); nw = floor(size(x, 2) / N); nc = size(x, 1);
f = (0:floor(N/2)) * fs / N;
bandS = f >= 1 & f <= 50; bandL = f >= lineFreq - 1 & f <= lineFreq + 1;
M = nan(nc, nw, 6);
for w = 1:nw
    seg = double(x(:, (w-1)*N + (1:N)))';         % N x channels
    Y = abs(fft(seg)) / N; P = Y(1:floor(N/2)+1, :); P(2:end-1, :) = 2 * P(2:end-1, :);
    M(:, w, 1) = mean(P(bandS, :), 1)';
    M(:, w, 2) = mean(P(bandL, :), 1)';
    M(:, w, 3) = sqrt(mean(seg.^2, 1))';
    M(:, w, 4) = max(abs(diff(seg)), [], 1)';
    M(:, w, 5) = (sum(abs(diff(sign(seg))), 1) / (N - 1))';
    mu = mean(seg, 1); m2 = mean((seg - mu).^2, 1); m4 = mean((seg - mu).^4, 1);
    M(:, w, 6) = (m4 ./ m2.^2)';
end
end
