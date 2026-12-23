%RUN_QUALITY  Per-participant quality metrics of the pre-processed data (EQI also for the
%   filtered-only signal, columns *_raw_*, i.e. before bad-channel interpolation and ASR).
%   Input : the pre-processed files written by run_preprocessing (<output>/mat, see
%   neumaad.dataPaths) and the filtered-only EEG it saves in work/filtered, so run
%   run_preprocessing first; the raw recordings (frame timing, stream coverage).
%   Output (quality/): quality_summary.csv, eqi_channels.csv,
%   eqi_reference.mat. Figures: code/python/scripts/quality_figures.py.
here = fileparts(mfilename('fullpath')); addpath(fileparts(here)); neumaad.setup();
P = neumaad.dataPaths();
preDir = fullfile(P.output, 'mat');
qDir = P.quality; if ~isfolder(qDir), mkdir(qDir); end
files = dir(fullfile(preDir, '*_preprocessed.mat'));
n = numel(files); fs = 300;
adW = cell(n, 1); D = cell(n, 1); REC = cell(n, 1); acc = [];
expectedFrames = struct('V1', 2871, 'V2', 2873, 'V3', 2871);
N = fs;                                                            % EQI window: 1 s

%% pass 1: normative EQI database (Fickling et al. 2019: 'clean' EEG)
% Reference windows: pre-processed EEG of the whole video, all participants, per channel;
% only windows of good (not interpolated) channels that ASR left completely unchanged.
for i = 1:n
    L = load(fullfile(preDir, files(i).name)); d = L.data;
    rec = neumaad.readRecording(fullfile(P.xdf, [d.SubjectID '.xdf']));
    s = d.Segments; v = s.film_part1.eeg(1):s.film_part2.eeg(2);   % whole video
    W = load(fullfile(P.work, 'filtered', [d.SubjectID '_filtered.mat'])); d.EEG.data_filtered = W.filtered;
    xa = double(d.EEG.data(:, v)); xf = double(d.EEG.data_filtered(:, v));
    untouched = movsum(abs(xf - xa) > 1e-6, [0 N - 1], 2, 'Endpoints', 'discard') == 0;
    untouched(logical(d.EEG.interpolated), :) = false;
    acc = neumaad.eqiAccumulate(acc, neumaad.eqiSliding(xa, fs), untouched);
    adW{i} = (s.ad.eeg(1) - v(1) + 1):(s.ad.eeg(2) - v(1) + 1 - N + 1);   % windows fully inside the ad
    D{i} = rmfield(d, {'Questionnaire'}); REC{i} = rec; D{i}.video = v;
end
R = neumaad.eqiReferenceClean(acc, D{1}.EEG.channels);
R.description = ['Normative database: 1-s windows (sliding by one sample) of the pre-processed EEG of the whole video, ', ...
    'pooled over all released participants, per channel; only good channels and windows not modified by ASR'];
save(fullfile(qDir, 'eqi_reference.mat'), 'R');

%% pass 2: scores and other metrics
T = table(); C = table(); BADS = table();
for i = 1:n
    d = D{i}; rec = REC{i}; s = d.Segments; sid = string(d.SubjectID);
    B = neumaad.segmentBounds(rec); tOn = B.onset; tOff = B.offset;   % segment times (s)
    iA = strcmp(B.segment, 'ad'); i1 = strcmp(B.segment, 'film_part1'); i2 = strcmp(B.segment, 'film_part2');
    % 'raw' = filtered only (0.5-45 Hz, before bad-channel interpolation and ASR), so that both are
    % scored against the same normative database (same filter); 'pre' = final pre-processed EEG
    Mpre = neumaad.eqiSliding(d.EEG.data(:, d.video), fs); Mraw = neumaad.eqiSliding(d.EEG.data_filtered(:, d.video), fs);
    [~, Qpre] = neumaad.eqiScoreZ(Mpre, R); [~, Qraw] = neumaad.eqiScoreZ(Mraw, R);
    [~, QpreA] = neumaad.eqiScoreZ(Mpre, R, adW{i}); [~, QrawA] = neumaad.eqiScoreZ(Mraw, R, adW{i});
    clear Mpre Mraw
    A = d.Processing.eeg_asr;
    ra = s.ad.eeg(1):s.ad.eeg(2);
    xf = double(d.EEG.data_filtered); xa = double(d.EEG.data);
    gd = ~logical(d.Processing.eeg_bad_channels.mask);          % ASR ran on the good channels only
    asrAd = 100 * mean(any(abs(xf(gd, ra) - xa(gd, ra)) > 1e-6, 1));
    % % power removed by ASR in the quietest half of the video: 1-s windows of the good channels
    % ranked by the power of the filtered signal (as in quality/review/asr_review.py)
    nW = floor(numel(d.video) / fs); w = d.video(1:nW * fs);
    pw = sum(reshape(sum(xf(gd, w).^2, 1), fs, nW), 1); rmv = sum(reshape(sum((xf(gd, w) - xa(gd, w)).^2, 1), fs, nW), 1);
    [~, o] = sort(pw, 'descend'); quiet = o(floor(nW / 2) + 1:end);
    asrQuiet = 100 * sum(rmv(quiet)) / sum(pw(quiet));
    % --- flat / noisy channels (raw high-passed and filtered data, whole recording)
    Bc = d.Processing.eeg_bad_channels;   % detected before ASR (neumaad.detectBadChannels)
    flat = Bc.flat; zAmp = Bc.amp_robust_z; corr3 = Bc.corr_top3; zLine = Bc.line_noise_z;
    bad = d.EEG.channels(logical(Bc.mask));
    % --- eye tracking (recorded samples, before interpolation)
    et = rec.et.data;
    vE = s.film_part1.et(1):s.film_part2.et(2); aE = s.ad.et(1):s.ad.et(2);
    L_ok = all(isfinite(et(1:2, :)), 1); R_ok = all(isfinite(et(4:5, :)), 1); any_ok = L_ok | R_ok;
    nExpV = (tOff(i2) - tOn(i1)) * 120; nExpA = (tOff(iA) - tOn(iA)) * 120;
    q = [false, ~any_ok(vE), false]; dq = diff(q); runs = (find(dq == -1) - find(dq == 1)) / 120;
    fl = d.ET.flags(:, vE); flA = d.ET.flags(:, aE);
    % --- synchronisation
    ft = rec.markers.frame_times; dt = diff(ft);
    vers = d.AdVersion; covV = (s.film_part2.eeg(2) - s.film_part1.eeg(1) + 1) / ((tOff(i2) - tOn(i1)) * fs);
    row = table(sid, string(vers), ...
        Qraw.total_mean, Qpre.total_mean, QrawA.total_mean, QpreA.total_mean, ...
        Qraw.pct_clean, Qpre.pct_clean, QrawA.pct_clean, QpreA.pct_clean, ...
        Qraw.pct_excellent, Qpre.pct_excellent, Qraw.pct_good_or_better, Qpre.pct_good_or_better, ...
        QpreA.pct_excellent, QpreA.pct_good_or_better, ...
        Qraw.pct_poor, Qpre.pct_poor, Qraw.pct_bad, Qpre.pct_bad, ...
        A.pct_samples_modified, asrAd, A.pct_power_removed, asrQuiet, numel(bad), string(strjoin(bad, ' ')), ...
        100 * mean(any_ok(vE)), 100 * mean(any_ok(aE)), 100 * mean(L_ok(vE) & R_ok(vE)), ...
        numel(runs), max([runs 0]), sum(runs > 0.150), ...
        100 * mean(fl(1, :) == 1), 100 * mean(fl(1, :) == 2), 100 * mean(flA(1, :) == 2), ...
        numel(ft), expectedFrames.(vers), 1000 * mean(dt), 1000 * std(dt), 1000 * max(dt), sum(dt > 1.5 / 15), ...
        ft(end) - ft(1) - (numel(ft) - 1) / 15, rec.eeg.fs_effective, rec.et.fs_effective, ...
        covV, min(s.film_part2.et(2) - s.film_part1.et(1) + 1, nExpV) / nExpV, ...
        ft(1) - rec.eeg.times(1), ft(1) - rec.et.times(1), rec.eeg.times(end) - rec.markers.end_time, rec.et.times(end) - rec.markers.end_time, ...
        'VariableNames', {'subject', 'version', ...
        'eqi_total_raw_video', 'eqi_total_pre_video', 'eqi_total_raw_ad', 'eqi_total_pre_ad', ...
        'eqi_pct_clean_raw_video', 'eqi_pct_clean_pre_video', 'eqi_pct_clean_raw_ad', 'eqi_pct_clean_pre_ad', ...
        'eqi_pct_excellent_raw_video', 'eqi_pct_excellent_pre_video', 'eqi_pct_good_or_better_raw_video', 'eqi_pct_good_or_better_pre_video', ...
        'eqi_pct_excellent_pre_ad', 'eqi_pct_good_or_better_pre_ad', ...
        'eqi_pct_poor_raw_video', 'eqi_pct_poor_pre_video', 'eqi_pct_bad_raw_video', 'eqi_pct_bad_pre_video', ...
        'asr_pct_samples_modified', 'asr_pct_samples_modified_ad', 'asr_pct_power_removed', 'asr_pct_power_removed_quiet50', 'n_bad_channels', 'bad_channels', ...
        'et_pct_valid_any_eye_video', 'et_pct_valid_any_eye_ad', 'et_pct_valid_both_eyes_video', ...
        'et_n_gaps_video', 'et_max_gap_s_video', 'et_n_gaps_over_150ms_video', ...
        'et_pct_interpolated_video', 'et_pct_missing_after_interp_video', 'et_pct_missing_after_interp_ad', ...
        'n_frame_markers', 'n_frames_expected', 'frame_interval_mean_ms', 'frame_interval_sd_ms', 'frame_interval_max_ms', 'n_frame_intervals_over_100ms', ...
        'video_duration_minus_nominal_s', 'eeg_fs_effective', 'et_fs_effective', ...
        'eeg_coverage_video', 'et_coverage_video', 'eeg_lead_before_video_s', 'et_lead_before_video_s', 'eeg_after_end_marker_s', 'et_after_end_marker_s'});
    T = [T; row]; %#ok<AGROW>
    C = [C; table(repmat(sid, 19, 1), d.EEG.channels', Qraw.total_channel', Qpre.total_channel', ...
        Qraw.pct_clean_channel', Qpre.pct_clean_channel', logical(d.EEG.interpolated(:)), ...
        A.pct_samples_modified_per_channel', flat', zAmp', corr3', zLine', ...
        'VariableNames', {'subject', 'channel', 'eqi_total_raw_video', 'eqi_total_pre_video', ...
        'eqi_pct_clean_raw_video', 'eqi_pct_clean_pre_video', 'interpolated', 'asr_pct_modified', 'flat', 'amp_robust_z', 'corr_top3', 'line_noise_z'})]; %#ok<AGROW>
    fprintf('%s EQI total raw %.2f -> pre %.2f, %% clean %.1f -> %.1f | bad: %s | ET valid %.1f%% | frames %d\n', sid, Qraw.total_mean, Qpre.total_mean, Qraw.pct_clean, Qpre.pct_clean, strjoin(bad, ' '), T.et_pct_valid_any_eye_video(end), numel(ft));
end
writetable(T, fullfile(qDir, 'quality_summary.csv'));
writetable(C, fullfile(qDir, 'eqi_channels.csv'));
