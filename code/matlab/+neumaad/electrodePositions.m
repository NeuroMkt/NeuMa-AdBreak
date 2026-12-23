function P = electrodePositions(labels)
%NEUMAAD.ELECTRODEPOSITIONS  Idealised 10-20 positions (unit sphere) of the DSI-24 scalp channels.
%   P = neumaad.electrodePositions(labels)  ->  n x 3 [x y z], x towards the nose,
%   y towards the left ear, z towards the vertex. Polar angle from Cz and azimuth from
%   the nose (positive to the left) follow the 10-20 system: 10-20 % steps of 18 deg on
%   the midline / circumference; F3/F4/P3/P4 at 50.5 deg polar angle, 39.6 deg from the
%   midline sagittal plane.
tab = { ...
    'Fp1', 90, 18;  'Fp2', 90, -18; 'F7', 90, 54;  'F8', 90, -54; ...
    'T3', 90, 90;   'T4', 90, -90;  'T5', 90, 126; 'T6', 90, -126; ...
    'O1', 90, 162;  'O2', 90, -162; 'Fz', 45, 0;   'Cz', 0, 0;  'Pz', 45, 180; ...
    'C3', 45, 90;   'C4', 45, -90;  'F3', 50.5, 39.6; 'F4', 50.5, -39.6; ...
    'P3', 50.5, 140.4; 'P4', 50.5, -140.4};
P = zeros(numel(labels), 3);
for i = 1:numel(labels)
    k = find(strcmpi(tab(:, 1), labels{i}), 1);
    assert(~isempty(k), 'no position for channel %s', labels{i});
    th = deg2rad(tab{k, 2}); ph = deg2rad(tab{k, 3});
    P(i, :) = [sin(th) * cos(ph), sin(th) * sin(ph), cos(th)];
end
end
