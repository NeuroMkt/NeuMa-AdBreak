%% NeuMa-AdBreak: quick start with the raw data (participant S01)
% Loads the raw recording of one participant (XDF file: EEG, eye tracking and stimulus
% markers), cuts it into the parts of the video, and reads the participant's questionnaire
% answers.
%
% Everything needed is in this folder: just run the script (MATLAB, no toolboxes).
% The XDF reader (xdf-Matlab, BSD-2 licence) is included in external/xdf-Matlab.

here = fileparts(which('quickstart_raw'));          % this folder (quickstart/matlab)
addpath(here);
rawDir = fullfile(here, '..', 'data', 'raw');       % example data: S01

%% 1. Load the recording
% rec.eeg and rec.et: data (channels x samples), times (s, recording clock) and labels.
% rec.markers.frame_times: onset of every video frame.
rec = neumaad.readRecording(fullfile(rawDir, 'S01.xdf'));
fprintf('EEG: %d channels x %d samples at %g Hz\n', size(rec.eeg.data), rec.eeg.fs);
fprintf('Eye tracking: %d channels x %d samples at %g Hz\n', size(rec.et.data), rec.et.fs);
fprintf('Video frames: %d (15 per second)\n', rec.markers.n_frames);
disp(rec.eeg.labels)        % 19 scalp channels, A2 (ear clip), X1-X3 (unused) and TRG (unused)
disp(rec.et.labels)         % gaze x/y (fraction of the screen) and pupil diameter (mm), per eye

%% 2. The parts of the video
% Frame ranges of each part are in config/ad_timing.csv; the version of the advertisement
% that the participant watched is recognised from the number of video frames.
% eeg_start/eeg_end and et_start/et_end: first and last sample of each part.
B = neumaad.segmentBounds(rec);
disp(B(:, {'segment', 'frame_start', 'frame_end', 'duration', 'eeg_start', 'eeg_end', 'et_start', 'et_end'}))

%% 3. Cut the recording into these parts
seg = neumaad.segmentRecording(rec);               % seg.<part>.eeg, .eeg_times, .et, .et_times
t0 = rec.markers.frame_times(1);                    % onset of the first video frame
x = seg.ad.eeg(strcmp(rec.eeg.labels, 'Pz'), :);
figure; plot(seg.ad.eeg_times - t0, x - mean(x));
xlabel('time from video onset (s)'); ylabel('Pz (\muV, mean removed)');
title('Raw EEG during the advertisement');

%% 4. Gaze during one product
g = seg.product2.et;
figure; plot(g(strcmp(rec.et.labels, 'left_x'), :), g(strcmp(rec.et.labels, 'left_y'), :), '.');
set(gca, 'YDir', 'reverse'); axis([0 1 0 1]);
xlabel('x (fraction of screen width)'); ylabel('y (fraction of screen height)');
title('Left-eye gaze during product 2');

%% 5. Questionnaire answers
% One row per participant; sheet 'Codebook' explains every column.
Q = readtable(fullfile(rawDir, 'NeuMa-AdBreak_Questionnaire.xlsx'), 'Sheet', 'Responses', ...
    'VariableNamingRule', 'preserve');
answersS01 = Q(strcmp(Q.Subject_ID, 'S01'), :);
disp(answersS01(:, 1:8))
