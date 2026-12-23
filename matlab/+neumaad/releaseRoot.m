function root = releaseRoot()
%NEUMAAD.RELEASEROOT  Folder holding config/ and data/: the nearest parent folder of this
%   package that contains config/ad_timing.csv (the release folder, or a stand-alone
%   quick-start folder).
root = fileparts(fileparts(mfilename('fullpath')));   % folder containing +neumaad
while ~isfile(fullfile(root, 'config', 'ad_timing.csv'))
    up = fileparts(root);
    if strcmp(up, root), error('neumaad:releaseRoot', 'config/ad_timing.csv not found'); end
    root = up;
end
end
