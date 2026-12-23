function M = eqiSliding(x, fs, lineFreq)
%NEUMAAD.EQISLIDING  EEG Quality Index metrics with a 1-s window sliding by one sample.
%   M = neumaad.eqiSliding(x, fs, 50) -> channels x windows x 6 (single), x channels x samples (uV).
%   As Fickling et al. (2019, IEEE IEMCON, "Good data? The EEG Quality Index for automated
%   assessment of signal quality"): for every sample a window from 500 ms before to 500 ms
%   after (N = fs samples; only complete windows), six metrics:
%     1 mean single-sided amplitude spectrum, 1-50 Hz      (|FFT|/N, x2; 1-Hz bins)
%     2 line noise: mean single-sided amplitude, lineFreq +/- 1 Hz (50 Hz mains here; the
%       paper used 59-61 Hz for 60 Hz mains)
%     3 RMS amplitude
%     4 maximum gradient, max |x(n) - x(n-1)|
%     5 zero-crossing rate, sum |sgn(x(n)) - sgn(x(n-1))| / (N - 1)
%     6 kurtosis (non-excess, biased)
%   Spectral metrics use a sliding DFT (|movsum(x .* exp(-i 2 pi k n / N))| = |FFT bin k| of
%   each window), so every window is evaluated exactly without computing one FFT per sample.
if nargin < 3, lineFreq = 50; end
N = round(fs); [nc, ns] = size(x); nw = ns - N + 1;
fk = (0:floor(N / 2)) * fs / N;
kS = find(fk >= 1 & fk <= 50) - 1; kL = find(fk >= lineFreq - 1 & fk <= lineFreq + 1) - 1;
n = 0:ns - 1;
M = zeros(nc, nw, 6, 'single');
mv = @(v) movsum(v, [0 N - 1], 2, 'Endpoints', 'discard');    % window starting at each sample
for c = 1:nc
    xc = double(x(c, :));
    aS = zeros(1, nw); aL = zeros(1, nw);
    for k = kS, aS = aS + abs(mv(xc .* exp(-2i * pi * k * n / N))); end
    for k = kL, aL = aL + abs(mv(xc .* exp(-2i * pi * k * n / N))); end
    M(c, :, 1) = 2 * aS / N / numel(kS);
    M(c, :, 2) = 2 * aL / N / numel(kL);
    s1 = mv(xc); s2 = mv(xc.^2); s3 = mv(xc.^3); s4 = mv(xc.^4);
    mu = s1 / N;
    M(c, :, 3) = sqrt(s2 / N);
    g = abs(diff(xc));                                   % gradients inside a window: N - 1 pairs
    M(c, :, 4) = movmax(g, [0 N - 2], 'Endpoints', 'discard');
    z = abs(diff(sign(xc)));
    M(c, :, 5) = movsum(z, [0 N - 2], 'Endpoints', 'discard') / (N - 1);
    m2 = s2 / N - mu.^2;
    m4 = s4 / N - 4 * mu .* s3 / N + 6 * mu.^2 .* s2 / N - 3 * mu.^4;
    M(c, :, 6) = m4 ./ m2.^2;
end
end
