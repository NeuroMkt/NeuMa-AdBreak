function data = readPreprocessed(file)
%NEUMAAD.READPREPROCESSED  Load Sxx_preprocessed.mat or Sxx_preprocessed.h5 into one struct.
%   data = neumaad.readPreprocessed('data/derivatives/preprocessed/h5/S01_preprocessed.h5')
%   returns the same structure as load('..._preprocessed.mat').data: arrays as channels x
%   samples, text as char, lists of text (channel names, segment names) as cell arrays.
[~, ~, ext] = fileparts(file);
if strcmpi(ext, '.mat')
    L = load(file, 'data'); data = L.data; return
end
info = h5info(file);
data = readGroup(file, info);
end

function s = readGroup(file, g)
s = struct();
for k = 1:numel(g.Datasets)
    d = g.Datasets(k); name = d.Name;
    p = [g.Name '/' name]; if startsWith(p, '//'), p = p(2:end); end
    v = h5read(file, p);
    isCell = ~isempty(d.Attributes) && any(strcmp({d.Attributes.Name}, 'matlab_class'));
    if ischar(v)
        v = v(:)'; if isempty(v), v = ''; end
        if isCell, v = {v}; end
    elseif isstring(v) || iscell(v)
        v = cellstr(v);
        if isCell, v = v(:)'; else, v = v{1}; if isempty(v), v = ''; end, end
    elseif ~isscalar(v) && ismatrix(v) && min(size(v)) > 1
        v = v';                                % h5py (row-major) -> MATLAB orientation
    elseif isvector(v)
        v = v(:)';                             % vectors as rows, as saved from MATLAB
    end
    s.(name) = v;
end
for k = 1:numel(g.Groups)
    [~, name] = fileparts(g.Groups(k).Name);
    s.(name) = readGroup(file, g.Groups(k));
end
end
