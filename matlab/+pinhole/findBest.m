function res = findBest(res)
%FINDBEST Best pinhole diameters from a sweep result.
%
%   res = pinhole.findBest(res)
%
%   Fills res.best.mono.<metric>(iObj, iWave) and
%   res.best.broad.<metric>(iObj, iSource) (diameters in m) from the
%   metric arrays of pinhole.sweep.  Kept separate from the sweep so the
%   optimum rule can be changed and re-applied to saved results without
%   recomputing any PSFs.
%
%   Rules (see pinhole.bestDiameter)
%     mtf50, mtf50x, mtf50y - 'max'
%     ee50                - 'min'
%     peakGain, axialGain - 'firstmax'.  The on-axis gain has equal-height
%                           maxima at 1, 3, 5, ... open Fresnel zones;
%                           Rayleigh's criterion is the first.
%
%   See also pinhole.sweep, pinhole.bestDiameter.

arguments
    res (1,1) struct
end

rule = struct('mtf50', "max", 'mtf50x', "max", 'mtf50y', "max", 'ee50', "min", ...
    'peakGain', "firstmax", 'axialGain', "firstmax");
% Results saved before a metric existed (e.g. mtf50x) skip that metric.
metrics = intersect(string(fieldnames(rule))', string(fieldnames(res.mono))', 'stable');

[~, nO, nW] = size(res.mono.mtf50);
nS = size(res.broad.mtf50, 3);
if isempty(res.sources), nS = 0; end

for k = metrics
    res.best.mono.(k)  = nan(nO, nW);
    res.best.broad.(k) = nan(nO, nS);
    for iO = 1:nO
        for iW = 1:nW
            res.best.mono.(k)(iO, iW) = pinhole.bestDiameter(res.D, ...
                res.mono.(k)(:, iO, iW)', rule.(k));
        end
        for iS = 1:nS
            res.best.broad.(k)(iO, iS) = pinhole.bestDiameter(res.D, ...
                res.broad.(k)(:, iO, iS)', rule.(k));
        end
    end
end
res.bestRules = rule;
end
