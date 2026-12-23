function test_mat_h5()
%TEST_MAT_H5  neumaad.readPreprocessed gives identical structures from .mat and .h5 (all participants).
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root, 'code', 'matlab'));
pre = neumaad.dataPaths().preprocessed;
files = dir(fullfile(pre, 'mat', '*_preprocessed.mat'));
for i = 1:numel(files)
    a = neumaad.readPreprocessed(fullfile(files(i).folder, files(i).name));
    b = neumaad.readPreprocessed(fullfile(pre, 'h5', strrep(files(i).name, '.mat', '.h5')));
    compare(a, b, files(i).name);
end
fprintf('test_mat_h5: PASSED (%d participants)\n', numel(files));
end

function compare(a, b, path)
if isstruct(a)
    fa = sort(fieldnames(a)); fb = sort(fieldnames(b));
    assert(isequal(fa, fb), '%s: fields differ', path);
    for k = 1:numel(fa), compare(a.(fa{k}), b.(fa{k}), [path '.' fa{k}]); end
elseif ischar(a) || iscell(a)
    assert(isequal(a, b), '%s differs', path);
else
    assert(isequaln(double(a), double(b)) && isequal(size(a), size(b)), '%s differs (%s vs %s)', path, mat2str(size(a)), mat2str(size(b)));
end
end
