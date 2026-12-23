function P = dataPaths()
%NEUMAAD.DATAPATHS  Locations of the data used by the scripts and tests.
%   Two layouts are recognised (root = folder holding config/ and data/):
%   release layout : data/xdf, data/questionnaires, data/derivatives/preprocessed/{mat,h5}
%   download layout: data/raw          (contents of the figshare item "Raw")
%                    data/preprocessed (contents of the figshare item "PreProcessed")
%   P.xdf           folder with Sxx.xdf
%   P.questionnaire the questionnaire workbook
%   P.preprocessed  folder holding mat/ and h5/ with the released pre-processed files
%   P.output        where run_preprocessing/mat_to_h5 write (data/reproduced in the download
%                   layout, so that downloaded files are never overwritten)
%   P.quality       where run_quality writes quality_summary.csv and eqi_channels.csv
%   P.work          internal intermediate files (filtered-only EEG used by run_quality)
root = neumaad.releaseRoot();
d = fullfile(root, 'data');
P.root = root;
if isfolder(fullfile(d, 'xdf'))                       % release layout
    P.xdf = fullfile(d, 'xdf');
    P.questionnaire = fullfile(d, 'questionnaires', 'NeuMa-AdBreak_Questionnaire.xlsx');
    P.preprocessed = fullfile(d, 'derivatives', 'preprocessed');
    P.output = P.preprocessed;
else                                                  % download layout
    P.xdf = fullfile(d, 'raw');
    P.questionnaire = fullfile(d, 'raw', 'NeuMa-AdBreak_Questionnaire.xlsx');
    P.preprocessed = fullfile(d, 'preprocessed');
    P.output = fullfile(d, 'reproduced');
end
P.quality = fullfile(root, 'quality');
P.work = fullfile(root, 'work');
end
