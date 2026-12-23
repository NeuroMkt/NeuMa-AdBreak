function acc = eqiAccumulate(acc, M, keep)
%NEUMAAD.EQIACCUMULATE  Add reference windows to running sums (see eqiReferenceClean).
%   acc = neumaad.eqiAccumulate(acc, M, keep); M channels x windows x 6, keep channels x windows
%   logical (windows that enter the normative database). Start with acc = [].
[nc, ~, nm] = size(M);
if isempty(acc), acc = struct('n', zeros(nc, nm), 's1', zeros(nc, nm), 's2', zeros(nc, nm)); end
for c = 1:nc
    k = keep(c, :);
    for m = 1:nm
        v = double(M(c, k, m)); v = v(isfinite(v));
        acc.n(c, m) = acc.n(c, m) + numel(v);
        acc.s1(c, m) = acc.s1(c, m) + sum(v);
        acc.s2(c, m) = acc.s2(c, m) + sum(v.^2);
    end
end
end
