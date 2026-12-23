function R = eqiReferenceClean(acc, labels)
%NEUMAAD.EQIREFERENCECLEAN  Normative EQI database (mean and SD per channel and metric).
%   R = neumaad.eqiReferenceClean(acc, labels), acc from neumaad.eqiAccumulate:
%   running sums over the reference windows (n, sum, sum of squares; channels x 6).
R.mean = acc.s1 ./ acc.n;
R.sd = sqrt(max(acc.s2 ./ acc.n - R.mean.^2, 0) .* acc.n ./ max(acc.n - 1, 1));
R.n_windows = acc.n;
R.channels = labels;
R.metrics = {'amplitude_1_50Hz', 'line_noise', 'rms', 'max_gradient', 'zero_crossing_rate', 'kurtosis'};
end
