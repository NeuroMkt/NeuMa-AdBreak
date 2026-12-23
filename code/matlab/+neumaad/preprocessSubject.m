function D = preprocessSubject(xdfFile, subjectID, adVersion, Q, opts)
%NEUMAAD.PREPROCESSSUBJECT  Raw release XDF -> pre-processed EEG/ET structure.
%   D = neumaad.preprocessSubject('data/xdf/S01.xdf', 'S01', 'V1', Subjects.S01)
%   EEG : 19 scalp channels, 0.5-45 Hz zero-phase FIR; flat/noisy channels flagged
%         (neumaad.detectBadChannels); ASR (k = 20) on the good channels; bad channels then
%         replaced by spherical-spline interpolation of the cleaned good channels.
%         EEG.data is the final signal, EEG.data_filtered the filtered signal before
%         channel rejection, ASR and interpolation (kept in memory only: run_preprocessing
%         stores it in work/filtered and removes it from the released files);
%         EEG.interpolated marks the bad channels.
%   ET  : linear interpolation of gaps <= 150 ms (gaze and pupil), longer gaps NaN + flagged.
%   Times are seconds relative to the onset of video frame 1. Segments.<name>.eeg / .et hold the
%   first and last sample of each video segment (1-based, inclusive), identical for raw
%   (readRecording + segmentBounds) and pre-processed data.
if nargin < 5, opts = struct(); end
if ~isfield(opts, 'band'), opts.band = [0.5 45]; end
if ~isfield(opts, 'asr_cutoff'), opts.asr_cutoff = 20; end
if ~isfield(opts, 'et_max_gap'), opts.et_max_gap = 0.150; end
scalp = {'Fp1','Fp2','F7','F3','Fz','F4','F8','T3','C3','Cz','C4','T4','T5','P3','Pz','P4','T6','O1','O2'};

rec = neumaad.readRecording(xdfFile);
B = neumaad.segmentBounds(rec);
t0 = rec.markers.frame_times(1);

% ---- EEG
[ok, idx] = ismember(scalp, rec.eeg.labels); assert(all(ok), 'missing scalp channels');
xr = rec.eeg.data(idx, :);
[xf, F] = neumaad.filterEEG(xr, rec.eeg.fs, opts.band);
Bc = neumaad.detectBadChannels(xr - mean(xr, 2), xf, rec.eeg.fs, scalp);
good = ~logical(Bc.mask);
xa = xf;
[xa(good, :), A] = neumaad.runASR(xf(good, :), rec.eeg.fs, opts.asr_cutoff, scalp(good));
pc = nan(1, numel(scalp)); pc(good) = A.pct_samples_modified_per_channel;
A.pct_samples_modified_per_channel = pc;   % NaN for interpolated channels
A.channels_used = strjoin(scalp(good), ' ');
A.note = 'ASR on the good channels only; percentages refer to those channels';
xa = neumaad.interpolateChannels(xa, scalp, ~good);
D.SubjectID = subjectID;
D.AdVersion = adVersion;
D.EEG.data = single(xa);                 % filtered + ASR + bad channels interpolated
D.EEG.data_filtered = single(xf);        % filtered only (before ASR)
D.EEG.times = rec.eeg.times - t0;
D.EEG.fs = rec.eeg.fs;
D.EEG.channels = scalp;
D.EEG.interpolated = double(~good);     % 1 = bad channel, interpolated
D.EEG.unit = 'uV';
D.EEG.reference = 'average of ear clips A1 and A2 (DSI-24 hardware reference)';

% ---- ET
[ye, fl, G] = neumaad.interpolateET(rec.et.data, rec.et.times, rec.et.fs, opts.et_max_gap);
D.ET.data = single(ye);
D.ET.flags = fl;
D.ET.flag_codes = '0 = recorded, 1 = linearly interpolated (gap <= 150 ms), 2 = missing (NaN)';
D.ET.times = rec.et.times - t0;
D.ET.fs = rec.et.fs;
D.ET.channels = rec.et.labels;
D.ET.units = 'gaze: normalised screen coordinates (0-1, origin top-left; Tobii active display area); pupil: mm';

% ---- markers and segments
D.Markers.frame_times = rec.markers.frame_times - t0;
D.Segments = neumaad.segmentStruct(B);

% ---- questionnaire (composite scores only; participant and version are given at the top level)
D.Questionnaire = rmfield(Q, intersect(fieldnames(Q), {'SubjectID', 'AdVersion'}));

% ---- processing record
D.Processing.eeg_filter = F;
D.Processing.eeg_bad_channels = Bc;
D.Processing.eeg_asr = A;
D.Processing.eeg_interpolation = struct('method', 'spherical spline (Perrin et al. 1989; m = 4, 50 Legendre terms)', ...
    'positions', 'idealised 10-20 positions on a unit sphere (neumaad.electrodePositions)', ...
    'channels', Bc.channels);
Gc = struct();                           % per-channel statistics as vectors (HDF5-friendly)
for f = fieldnames(G)', Gc.(f{1}) = [G.(f{1})]; end
D.Processing.et_interpolation = struct('method', 'linear in time', 'max_gap_s', opts.et_max_gap, ...
    'per_channel', Gc);
D.Processing.source_file = rec.file;
end
