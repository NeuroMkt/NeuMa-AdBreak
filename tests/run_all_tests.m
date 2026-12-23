%RUN_ALL_TESTS  MATLAB tests of the NeuMa-AdBreak release (run from anywhere).
%   Python tests: from the release folder, `python -m pytest tests` (after this script,
%   which also writes tests/matlab_segments.mat and tests/matlab_questionnaire.mat for the
%   MATLAB-vs-Python tests).
here = fileparts(mfilename('fullpath')); addpath(here);
export_matlab_questionnaire();
test_mat_h5();
export_matlab_segments();
