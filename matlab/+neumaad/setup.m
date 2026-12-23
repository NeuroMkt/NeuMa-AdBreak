function setup(pathsFile)
%NEUMAAD.SETUP  Add xdf-Matlab (load_xdf) and clean_rawdata (ASR) to the MATLAB path.
%   neumaad.setup()            uses <release>/config/local_paths.json
%   neumaad.setup(jsonFile)    uses another JSON file with fields xdf_matlab, clean_rawdata
%   The toolbox folders are only added to the path, never modified. Paths may be written with
%   forward slashes (C:/toolboxes/xdf-Matlab) or backslashes (C:\toolboxes\xdf-Matlab).
if nargin < 1, pathsFile = fullfile(neumaad.releaseRoot(), 'config', 'local_paths.json'); end
txt = fileread(pathsFile);
try
    P = jsondecode(txt);
catch
    % Windows paths typed with single backslashes (C:\Users\...) are not valid JSON: accept them
    P = jsondecode(strrep(strrep(txt, '\\', '/'), '\', '/'));
end
if isfield(P, 'xdf_matlab') && isfolder(P.xdf_matlab), addpath(P.xdf_matlab); end
if isfield(P, 'clean_rawdata') && isfolder(P.clean_rawdata)
    addpath(P.clean_rawdata);
    % ASR core functions (asr_calibrate, asr_process, ...) live in private_2
    if isfolder(fullfile(P.clean_rawdata, 'private_2')), addpath(fullfile(P.clean_rawdata, 'private_2')); end
end
if isempty(which('load_xdf')), warning('neumaad:setup', 'load_xdf not found: set xdf_matlab in %s', pathsFile); end
end
