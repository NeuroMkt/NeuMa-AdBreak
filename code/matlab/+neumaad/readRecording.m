function rec = readRecording(xdfFile, cropMargin)
%NEUMAAD.READRECORDING  Load one NeuMa-AdBreak XDF file (EEG, eye tracking, frame markers).
%   rec = neumaad.readRecording(file)        drops samples > 20 s outside Arxi..telos
%   rec = neumaad.readRecording(file, [])    keeps everything
%
%   Uses load_xdf (xdf-Matlab) with its defaults (clock synchronisation and
%   jitter removal on), like pyxdf in the Python version.
%   rec.eeg / rec.et : data (channels x samples, double), times (LSL s), labels,
%                      fs (nominal; ET corrected to 120 Hz), fs_header, fs_effective
%   rec.markers      : labels, times, frame_times (onset of every video frame),
%                      start_time ('Arxi'), end_time ('telos'), n_frames
%   Sample indices are 1-based (MATLAB); Python uses 0-based half-open ranges.
if nargin < 2, cropMargin = 20; end
if isempty(which('load_xdf'))      % xdf-Matlab: bundled copy (quick-start folder) or config/local_paths.json
    ext = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'external', 'xdf-Matlab');
    if isfolder(ext), addpath(ext); else, neumaad.setup(); end
end
S = load_xdf(xdfFile);
[~, n, e] = fileparts(xdfFile);
rec.file = [n e];
for k = 1:numel(S)
    I = S{k}.info;
    switch I.type
        case 'Markers'
            rec.markers.labels = S{k}.time_series(:)';
            rec.markers.times = S{k}.time_stamps;
        case {'EEG', 'Eyetracker'}
            if strcmp(I.type, 'EEG'), key = 'eeg'; else, key = 'et'; end
            x = double(S{k}.time_series);
            if isempty(x), x = zeros(str2double(I.channel_count), 0); end
            st.data = x;
            st.times = S{k}.time_stamps;
            if isempty(st.times), st.times = zeros(1, 0); end
            st.labels = {};
            try
                ch = I.desc.channels.channel;
                st.labels = cellfun(@(c) c.label, ch, 'UniformOutput', false);
            catch
            end
            st.fs_header = str2double(I.nominal_srate);
            if strcmp(key, 'et'), st.fs = 120; else, st.fs = st.fs_header; end
            if isfield(I, 'effective_srate'), st.fs_effective = I.effective_srate; else, st.fs_effective = NaN; end
            st.n_dropped = 0;
            rec.(key) = st;
            clear st
    end
end
lab = rec.markers.labels;
i0 = find(strcmp(lab, 'Arxi'), 1, 'first');
i1 = find(strcmp(lab, 'telos'), 1, 'last');
rec.markers.frame_times = rec.markers.times(strcmp(lab, 'frame'));
rec.markers.start_time = rec.markers.times(i0);
rec.markers.end_time = rec.markers.times(i1);
rec.markers.n_frames = numel(rec.markers.frame_times);
if ~isempty(cropMargin)
    for key = {'eeg', 'et'}
        if isfield(rec, key{1})
            t = rec.(key{1}).times;
            keep = t >= rec.markers.start_time - cropMargin & t <= rec.markers.end_time + cropMargin;
            rec.(key{1}).n_dropped = sum(~keep);
            rec.(key{1}).data = rec.(key{1}).data(:, keep);
            rec.(key{1}).times = t(keep);
        end
    end
end
end
