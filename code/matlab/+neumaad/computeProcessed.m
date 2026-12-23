function P = computeProcessed(rawFile, rounding, cfg, products)
%NEUMAAD.COMPUTEPROCESSED  Rebuild the pre-processed (1-10) questionnaire table.
%   P = neumaad.computeProcessed(xlsx) reads sheet 'Responses' of NeuMa-AdBreak_Questionnaire.xlsx
%   (item-level answers, original scales; 'Raw Responses' of the pre-release raw workbook) and
%   returns the pre-processed (1-10) table, identical to sheet 'Cleaned Responses' of the
%   pre-release NeuMa-AdBreak_Questionnaire_processed_1to10.xlsx (same columns, order and values):
%     * Likert items rescaled: x10 = 1 + (x5 - 1) * 9/4 (choice-influence items unchanged)
%     * scale composites: mean of rescaled items, reverse-coded items as 11 - x
%     * product attitude: mean of the 4 rescaled attitude items
%   rounding: 'half_away' (default; release workbook, 2 decimals = round(x*100)/100),
%             'none' (full precision, used for the .mat/.h5 structures)
%     * purchase intention: round(median of the 4 original 1-5 entries), rescaled
%     * ground-truth columns per Ad_Version from config/ad_products.csv
%     * Education: short labels
%   Rules are read from config/questionnaire_scoring.json (shared with Python).
if nargin < 2 || isempty(rounding), rounding = 'half_away'; end
if nargin < 3 || isempty(cfg), cfg = neumaad.loadScoring(); end
if nargin < 4 || isempty(products)
    products = readtable(fullfile(neumaad.releaseRoot(), 'config', 'ad_products.csv'), ...
        'Encoding', 'UTF-8', 'TextType', 'string', 'Delimiter', ',');
end
if istable(rawFile), R = rawFile; else
    sh = 'Responses'; if ~any(strcmp(sheetnames(rawFile), sh)), sh = 'Raw Responses'; end
    R = readtable(rawFile, 'Sheet', sh, 'VariableNamingRule', 'preserve', 'TextType', 'string');
end
scales = cfg.scales; prods = cfg.products;
prefixes = string({prods.prefix});
scaleItems = string(vertcat(scales.items));
prodItems = strings(0); piItems = strings(0);
for p = prefixes
    prodItems = [prodItems, p + "_" + string(cfg.product_rescaled_items)']; %#ok<AGROW>
    piItems = [piItems, p + "_" + string(cfg.purchase_intention_items)']; %#ok<AGROW>
end
lastItems = strings(1, numel(scales));
for s = 1:numel(scales), it = string(scales(s).items); lastItems(s) = it(end); end
edu = cfg.education_short_labels;  % struct with mangled field names -> use containers.Map
eduMap = containers.Map(cellstr(fieldLabels(cfg)), cellstr(string(struct2cell(edu))));

P = table();
cols = string(R.Properties.VariableNames);
for c = cols
    if any(c == piItems), continue; end
    for p = prefixes
        if c == p + "_Recalled"
            gt = groundTruth(R.Ad_Version, p, products);
            P.(p + "_GroundTruth_Name") = gt.name;
            P.(p + "_GroundTruth_Price") = gt.price;
            P.(p + "_GroundTruth_On_Offer") = gt.on_offer;
            P.(p + "_GroundTruth_Offer_Type") = gt.offer_type;
        end
    end
    if c == "Education"
        v = R.(c);
        for i = 1:numel(v)
            if ~ismissing(v(i)) && isKey(eduMap, char(v(i))), v(i) = string(eduMap(char(v(i)))); end
        end
        P.(c) = v;
    elseif any(c == scaleItems) || any(c == prodItems)
        P.(c) = rescale5to10(R.(c));
    else
        P.(c) = R.(c);
    end
    k = find(c == lastItems, 1);
    if ~isempty(k)
        P.(string(scales(k).output)) = applyRounding(scaleScore(R, scales(k)), rounding);
    end
    for p = prefixes
        if c == p + "_Attitude_Recommend"
            X = zeros(height(R), 0);
            for it = string(cfg.product_attitude_items)'
                X = [X, rescale5to10(R.(p + "_" + it))]; %#ok<AGROW>
            end
            P.(p + "_Attitude_Score") = applyRounding(meanIgnoreNaN(X), rounding);
        end
        if c == p + "_Familiarity"
            X = zeros(height(R), 0);
            for it = string(cfg.purchase_intention_items)'
                X = [X, double(R.(p + "_" + it))]; %#ok<AGROW>
            end
            P.(p + "_Purchase_Intention_Score") = rescale5to10(round(median(X, 2)));
        end
    end
end
end

function m = meanIgnoreNaN(X)
% row mean, summed sequentially in item order, ignoring NaN (as Python mean_ignore_nan)
s = zeros(size(X, 1), 1); n = zeros(size(X, 1), 1);
for j = 1:size(X, 2)
    x = X(:, j); ok = ~isnan(x); x(~ok) = 0;
    s = s + x; n = n + ok;
end
m = s ./ n; m(n == 0) = NaN;
end

function y = applyRounding(x, rounding)
switch rounding
    case 'half_away', y = round(x * 100) / 100;
    case 'none',      y = x;
    otherwise, error('unknown rounding %s', rounding);
end
end

function y = rescale5to10(x)
y = 1 + (double(x) - 1) * 9 / 4;
end

function s = scaleScore(R, sc)
items = string(sc.items); rev = string(sc.reverse);
X = zeros(height(R), numel(items));
for i = 1:numel(items)
    x = rescale5to10(R.(items(i)));
    if any(items(i) == rev), x = 11 - x; end
    X(:, i) = x;
end
s = meanIgnoreNaN(X);
end

function gt = groundTruth(version, prefix, products)
n = numel(version);
gt.name = strings(n, 1); gt.price = nan(n, 1); gt.on_offer = strings(n, 1); gt.offer_type = strings(n, 1);
for i = 1:n
    r = products(products.ad_version == version(i) & products.excel_prefix == prefix, :);
    gt.name(i) = r.product_name; gt.price(i) = r.price_eur;
    gt.on_offer(i) = r.on_offer; gt.offer_type(i) = r.offer_type;
end
end

function labels = fieldLabels(cfg)
% original (unmangled) keys of education_short_labels, in file order
txt = fileread(fullfile(neumaad.releaseRoot(), 'config', 'questionnaire_scoring.json'));
blk = regexp(txt, '"education_short_labels"\s*:\s*\{(.*?)\}', 'tokens', 'once');
labels = string(regexp(blk{1}, '"([^"]*)"\s*:', 'tokens'));
labels = labels(:)';
assert(numel(labels) == numel(fieldnames(cfg.education_short_labels)));
end
