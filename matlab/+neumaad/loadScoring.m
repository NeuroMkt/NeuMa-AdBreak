function cfg = loadScoring(jsonFile)
%NEUMAAD.LOADSCORING  Questionnaire scoring rules (config/questionnaire_scoring.json).
if nargin < 1, jsonFile = fullfile(neumaad.releaseRoot(), 'config', 'questionnaire_scoring.json'); end
fid = fopen(jsonFile, 'r', 'n', 'UTF-8'); txt = fread(fid, '*char')'; fclose(fid);
cfg = jsondecode(txt);
end
