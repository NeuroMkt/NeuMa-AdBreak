function [y, F] = filterEEG(x, fs, band, lpTransition)
%NEUMAAD.FILTEREEG  Zero-phase FIR band-pass (default 0.5-45 Hz), applied channel-wise.
%   [y, F] = neumaad.filterEEG(x, fs) with x channels x samples (uV).
%   1) the per-channel mean is removed (the DSI-24 data carry large DC offsets that the
%      finite stop-band attenuation of the high-pass would otherwise leave partly in);
%   2) high-pass: Hamming-windowed sinc FIR (fir1), pass-band edge 0.5 Hz, transition 0.5 Hz
%      (-6 dB cut-off 0.25 Hz), order 3.3*fs/0.5 = 1980 at 300 Hz (EEGLAB pop_eegfiltnew rule);
%   3) low-pass: pass-band edge 45 Hz, transition 5 Hz (cut-off 47.5 Hz, stop-band from 50 Hz,
%      so 50 Hz mains noise is suppressed), order 3.3*fs/5 = 198.
%   Linear-phase filters are applied once and their group delay is removed (zero phase,
%   no doubling of the order as with filtfilt); data are padded with the edge values.
if nargin < 3 || isempty(band), band = [0.5 45]; end
if nargin < 4 || isempty(lpTransition), lpTransition = 5; end
tbwHP = min(max(0.25 * band(1), 2), band(1));  % EEGLAB heuristic: 0.5 Hz here
tbwLP = lpTransition;
ordHP = 2 * ceil(3.3 / (tbwHP / fs) / 2);      % even order (Hamming: transition = 3.3/order)
ordLP = 2 * ceil(3.3 / (tbwLP / fs) / 2);
bHP = fir1(ordHP, (band(1) - tbwHP/2) / (fs/2), 'high', hamming(ordHP + 1));
if isfinite(band(2)), bLP = fir1(ordLP, (band(2) + tbwLP/2) / (fs/2), 'low', hamming(ordLP + 1)); end
x = double(x);
x = x - mean(x, 2);
y = applyZeroPhase(x, bHP);
if isfinite(band(2)), y = applyZeroPhase(y, bLP); else, ordLP = 0; tbwLP = NaN; end   % band(2) = Inf: high-pass only
F = struct('type', 'zero-phase Hamming-windowed sinc FIR (fir1), mean removal, high-pass then low-pass', ...
    'passband_Hz', band, 'highpass_cutoff_Hz', band(1) - tbwHP/2, 'highpass_transition_Hz', tbwHP, ...
    'highpass_order', ordHP, 'lowpass_cutoff_Hz', band(2) + tbwLP/2, 'lowpass_transition_Hz', tbwLP, ...
    'lowpass_order', ordLP, 'edge_padding', 'constant (first/last sample)');
end

function y = applyZeroPhase(x, b)
g = (numel(b) - 1) / 2;
xp = [repmat(x(:, 1), 1, g), x, repmat(x(:, end), 1, g)];
y = filter(b, 1, xp, [], 2);
y = y(:, 2*g + 1:end);
end
