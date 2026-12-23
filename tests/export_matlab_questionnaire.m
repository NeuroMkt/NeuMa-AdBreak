function export_matlab_questionnaire()
%EXPORT_MATLAB_QUESTIONNAIRE  Composite scores from the released workbook (neumaad.computeProcessed +
%   buildSubjects) -> tests/matlab_questionnaire.mat, compared with Python by
%   test_cross_language_questionnaire.py.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(here), 'code', 'matlab'));
P = neumaad.computeProcessed(neumaad.dataPaths().questionnaire, 'none');
Subjects = neumaad.buildSubjects(P);
assert(numel(fieldnames(Subjects)) == 44);
save(fullfile(here, 'matlab_questionnaire.mat'), 'Subjects');
fprintf('exported questionnaire structures (%d participants)\n', numel(fieldnames(Subjects)));
end
