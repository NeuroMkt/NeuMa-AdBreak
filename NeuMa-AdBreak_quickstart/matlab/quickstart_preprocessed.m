%% NeuMa-AdBreak: quick start with the pre-processed data (participant S01)
% Loads the pre-processed file of one participant and extracts the EEG and eye tracking of
% one part of the video, the video frame shown at each moment, and the questionnaire scores.
%
% Everything needed is in this folder: just run the script (MATLAB, no toolboxes).

here = fileparts(which('quickstart_preprocessed'));   % this folder (quickstart/matlab)
addpath(here);
preDir = fullfile(here, '..', 'data', 'preprocessed');  % example data: S01

%% 1. Load the participant
% The .h5 and .mat files have identical content; either can be used.
data = neumaad.readPreprocessed(fullfile(preDir, 'S01_preprocessed.h5'));
% or: L = load(fullfile(preDir, 'S01_preprocessed.mat')); data = L.data;
fprintf('%s watched version %s of the advertisement\n', data.SubjectID, data.AdVersion);
disp(fieldnames(data)')

%% 2. EEG of one part of the video
% data.Segments.<part>.eeg and .et = [first last] sample of that part
s = data.Segments;
disp(fieldnames(s)')
iA = s.ad.eeg(1):s.ad.eeg(2);
eeg = data.EEG.data(:, iA);                          % 19 channels x samples (microvolts)
t = data.EEG.times(iA);                              % seconds from the onset of the video
figure; plot(t, eeg(strcmp(data.EEG.channels, 'Pz'), :));
xlabel('time from video onset (s)'); ylabel('Pz (\muV)');
title('Pre-processed EEG during the advertisement');
bad = data.EEG.channels(logical(data.EEG.interpolated)); if isempty(bad), bad = {'none'}; end
fprintf('Interpolated channels: %s\n', strjoin(bad, ', '));

%% 3. Eye tracking of one part, with its quality flags
% flags: 0 = recorded, 1 = short gap (up to 150 ms) filled by interpolation, 2 = missing
et = data.ET; j = s.product2.et(1):s.product2.et(2);
gx = et.data(strcmp(et.channels, 'left_x'), j); gy = et.data(strcmp(et.channels, 'left_y'), j);
figure; plot(gx, gy, '.'); set(gca, 'YDir', 'reverse'); axis([0 1 0 1]);
xlabel('x (fraction of screen width)'); ylabel('y (fraction of screen height)');
title('Left-eye gaze during product 2');
f = et.flags(strcmp(et.channels, 'left_x'), j);
fprintf('Product 2, left eye: %.1f %% recorded, %.1f %% interpolated, %.1f %% missing\n', ...
    100 * mean(f == 0), 100 * mean(f == 1), 100 * mean(f == 2));

%% 4. Which video frame was on screen?
% Markers.frame_times = onset of every video frame, on the same time axis as EEG and eye tracking
ft = data.Markers.frame_times;
frameOfEEG = discretize(data.EEG.times, [ft, Inf]);  % frame shown at every EEG sample
fprintf('EEG sample %d was recorded while video frame %d was shown\n', iA(1), frameOfEEG(iA(1)));

%% 5. Questionnaire scores and pre-processing record
data.Questionnaire.Profile
data.Questionnaire.Stimuli.Products.Product2.GroundTruth            % what was shown
data.Questionnaire.Stimuli.Products.Product2.ParticipantResponse    % what the participant answered
data.Processing.eeg_asr

%% 6. One product from start to finish: product 3
% When was product 3 on screen? Its first and last sample give the time window and, through
% Markers.frame_times, the video frames.
p = 'product3';
iE = s.(p).eeg(1):s.(p).eeg(2);                      % EEG samples of product 3
iT = s.(p).et(1):s.(p).et(2);                        % eye-tracking samples of product 3
tWin = data.EEG.times(iE([1 end]));
frames = discretize(tWin, [ft, Inf]);
fprintf('Product 3 was on screen from %.2f to %.2f s after video onset (frames %d-%d)\n', ...
    tWin(1), tWin(2), frames(1), frames(2));
fprintf('That is EEG samples %d-%d and eye-tracking samples %d-%d\n', iE(1), iE(end), iT(1), iT(end));

% EEG of all 19 channels during product 3 (offset for display)
figure('Position', [100 100 900 600]);
X = data.EEG.data(:, iE); off = 40 * (size(X, 1):-1:1)';
plot(data.EEG.times(iE), X + off, 'k');
set(gca, 'YTick', flipud(off), 'YTickLabel', flipud(data.EEG.channels(:)));
xlabel('time from video onset (s)'); title('EEG during product 3 (channels offset by 40 \muV)');
xlim(tWin);

% Gaze and pupil during product 3 (missing samples are NaN)
tE = data.ET.times(iT); ch = @(n) data.ET.data(strcmp(data.ET.channels, n), iT);
figure('Position', [100 100 900 350]);
subplot(1, 2, 1);
plot(ch('left_x'), ch('left_y'), '.', ch('right_x'), ch('right_y'), '.');
set(gca, 'YDir', 'reverse'); axis([0 1 0 1]); legend('left eye', 'right eye');
xlabel('x (fraction of screen width)'); ylabel('y (fraction of screen height)');
title('Gaze during product 3');
subplot(1, 2, 2);
plot(tE, ch('left_pupil'), tE, ch('right_pupil')); legend('left eye', 'right eye');
xlabel('time from video onset (s)'); ylabel('pupil diameter (mm)'); xlim(tWin);
title('Pupil during product 3');

% The questionnaire for product 3 only
P = data.Questionnaire.Stimuli.Products.Product3;
fprintf('\nShown in version %s: %s\n', data.AdVersion, P.GroundTruth.product_name);
disp('What was shown (ground truth):'); disp(P.GroundTruth)
disp('What the participant answered:');  disp(P.ParticipantResponse)
