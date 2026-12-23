function [y, A] = runASR(x, fs, cutoff, labels)
%NEUMAAD.RUNASR  Artifact Subspace Reconstruction (clean_rawdata clean_asr), default k = 20.
%   [y, A] = neumaad.runASR(x, fs, 20, labels); x channels x samples, already high-passed.
%   Other clean_asr parameters are the toolbox defaults (window 0.5 s, max dims 0.66,
%   calibration data selected with clean_windows: max bad channels 0.075, tolerances
%   [-3.5 5.5], window 1 s; Euclidean ASR). Runs without EEGLAB.
%   A.pct_samples_modified : % of samples changed in at least one channel (> 1e-6 uV)
%   A.pct_power_removed    : 100 * sum((x-y).^2) / sum(x.^2) over all channels
%   A.pct_samples_modified_per_channel
if nargin < 3 || isempty(cutoff), cutoff = 20; end
if isempty(which('clean_asr')), neumaad.setup(); end
S.data = double(x); S.srate = fs; S.nbchan = size(x, 1); S.pnts = size(x, 2);
S.xmin = 0; S.xmax = (S.pnts - 1) / fs; S.trials = 1;
S.chanlocs = struct('labels', labels(:)');
S.event = struct('type', {}, 'latency', {}); S.urevent = S.event; S.epoch = [];
S.icaact = []; S.reject = []; S.stats = []; S.specdata = []; S.specicaact = []; S.etc = struct();
evalc('S2 = clean_asr(S, cutoff);');   % silence toolbox console output
y = S2.data;
d = abs(y - S.data) > 1e-6;
A = struct('cutoff', cutoff, 'toolbox', 'clean_rawdata 2.0 (ASR 0.13), clean_asr with defaults', ...
    'pct_samples_modified', 100 * mean(any(d, 1)), ...
    'pct_power_removed', 100 * sum((S.data(:) - y(:)).^2) / sum(S.data(:).^2), ...
    'pct_samples_modified_per_channel', 100 * mean(d, 2)');
end
