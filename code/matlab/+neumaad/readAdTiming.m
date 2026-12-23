function T = readAdTiming(csvFile)
%NEUMAAD.READADTIMING  Segment definitions (frame ranges) from config/ad_timing.csv.
%   One set of rows per video layout: V1 and V3 (2,871 frames) and V2 (2,873 frames);
%   neumaad.segmentBounds picks the rows whose n_frames_video matches the recording.
if nargin < 1, csvFile = fullfile(neumaad.releaseRoot(), 'config', 'ad_timing.csv'); end
opts = detectImportOptions(csvFile, 'TextType', 'string');
opts = setvartype(opts, {'versions', 'segment', 'label', 'frame_end', 'product_slot'}, 'string');
T = readtable(csvFile, opts);
end
