function [y, W] = interpolateChannels(x, labels, bad)
%NEUMAAD.INTERPOLATECHANNELS  Spherical-spline interpolation of bad channels (Perrin et al. 1989).
%   y = neumaad.interpolateChannels(x, labels, badMask)
%   x : channels x samples; bad channels are replaced by a spline of the good ones
%   (m = 4, Legendre series to order 50, constant term). Positions: idealised 10-20
%   locations on a unit sphere (neumaad.electrodePositions).
y = x; bad = logical(bad);
if ~any(bad), W = zeros(0, nnz(~bad)); return; end
P = neumaad.electrodePositions(labels);
g = ~bad;
G = @(A, Bm) legendreG(max(-1, min(1, A * Bm')));
Gg = G(P(g, :), P(g, :)); Gb = G(P(bad, :), P(g, :));
ng = nnz(g);
K = [Gg ones(ng, 1); ones(1, ng) 0];
Ki = pinv(K);
W = [Gb ones(nnz(bad), 1)] * Ki(:, 1:ng);
y(bad, :) = W * x(g, :);
end

function G = legendreG(c)
m = 4; N = 50;
G = zeros(size(c));
p0 = ones(size(c)); p1 = c;
for n = 1:N
    if n == 1, pn = p1; else, pn = ((2 * n - 1) .* c .* p1 - (n - 1) .* p0) / n; p0 = p1; p1 = pn; end
    G = G + (2 * n + 1) / (n * (n + 1))^m * pn;
end
G = G / (4 * pi);
end
