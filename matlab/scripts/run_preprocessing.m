%RUN_PREPROCESSING  Pre-process all released participants (EEG filter + ASR, ET interpolation).
%   Input : data/xdf/Sxx.xdf, data/questionnaires/NeuMa-AdBreak_Questionnaire.xlsx
%   Output: data/derivatives/preprocessed/mat/Sxx_preprocessed.mat  (variable 'data')
%           data/derivatives/preprocessed/preprocessing_log.csv
%           work/filtered/Sxx_filtered.mat (filtered-only EEG, internal: used by the quality
%           checks only, not part of the release packages)
%   The HDF5 versions are written from the .mat files by code/python/scripts/mat_to_h5.py.
here = fileparts(mfilename('fullpath')); addpath(fileparts(here));
neumaad.setup();
root = neumaad.releaseRoot();
outDir = fullfile(root, 'data', 'derivatives', 'preprocessed', 'mat');
if ~isfolder(outDir), mkdir(outDir); end
workDir = fullfile(root, 'work', 'filtered'); if ~isfolder(workDir), mkdir(workDir); end
P = neumaad.computeProcessed(fullfile(root, 'data', 'questionnaires', 'NeuMa-AdBreak_Questionnaire.xlsx'), 'none');
Subjects = neumaad.buildSubjects(P);
ids = string(P.Subject_ID); vers = string(P.Ad_Version);
if exist('onlySubjects', 'var'), sel = ismember(ids, string(onlySubjects)); ids = ids(sel); vers = vers(sel); end
log = table();
for i = 1:numel(ids)
    sid = char(ids(i)); tic;
    data = neumaad.preprocessSubject(fullfile(root, 'data', 'xdf', [sid '.xdf']), sid, char(vers(i)), Subjects.(sid));
    filtered = data.EEG.data_filtered; times = data.EEG.times; %#ok<NASGU>
    save(fullfile(workDir, [sid '_filtered.mat']), 'filtered', 'times', '-v7');
    data.EEG = rmfield(data.EEG, 'data_filtered');            % released files: final EEG only
    save(fullfile(outDir, [sid '_preprocessed.mat']), 'data', '-v7');
    A = data.Processing.eeg_asr; G = data.Processing.et_interpolation.per_channel;
    log = [log; table(string(sid), string(vers(i)), size(data.EEG.data, 2), size(data.ET.data, 2), ...
        A.pct_samples_modified, A.pct_power_removed, mean(G.pct_interpolated), mean(G.pct_missing), toc, ...
        'VariableNames', {'subject', 'version', 'eeg_samples', 'et_samples', 'asr_pct_samples_modified', ...
        'asr_pct_power_removed', 'et_pct_interpolated', 'et_pct_missing', 'seconds'})]; %#ok<AGROW>
    fprintf('%s %s ASR modified %.1f%% samples (%.1f%% power); ET interp %.2f%% missing %.2f%% (%.0f s)\n', ...
        sid, vers(i), A.pct_samples_modified, A.pct_power_removed, mean(G.pct_interpolated), mean(G.pct_missing), toc);
end
writetable(log, fullfile(root, 'data', 'derivatives', 'preprocessed', 'preprocessing_log.csv'));
