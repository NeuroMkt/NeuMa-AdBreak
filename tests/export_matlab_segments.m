function export_matlab_segments()
%EXPORT_MATLAB_SEGMENTS  MATLAB loader output for the MATLAB-vs-Python test
%   (tests/test_cross_language_segments.py). Writes tests/matlab_segments.mat.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'code', 'matlab')); neumaad.setup();
files = dir(fullfile(neumaad.dataPaths().xdf, 'S*.xdf'));
out = struct();
for i = 1:numel(files)
    sid = erase(files(i).name, '.xdf');
    rec = neumaad.readRecording(fullfile(files(i).folder, files(i).name));
    B = neumaad.segmentBounds(rec);
    s.bounds = [B.eeg_start B.eeg_end B.et_start B.et_end];
    s.onset = B.onset; s.offset = B.offset;
    s.eeg_times = rec.eeg.times; s.et_times = rec.et.times;
    if ismember(sid, {'S01', 'S16', 'S31'})
        seg = neumaad.segmentRecording(rec);
        s.ad_eeg = seg.ad.eeg; s.ad_et = seg.ad.et; s.product1_eeg = seg.product1.eeg; s.product1_et = seg.product1.et;
    end
    out.(sid) = s; clear s
end
save(fullfile(root, 'tests', 'matlab_segments.mat'), '-struct', 'out', '-v7');
fprintf('exported %d recordings\n', numel(files));
end
