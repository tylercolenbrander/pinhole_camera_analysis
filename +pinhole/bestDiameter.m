function [Dbest, vBest] = bestDiameter(D, v, goal)
%BESTDIAMETER Locate the optimum of a sharpness metric over pinhole diameter.
%
%   [Dbest, vBest] = pinhole.bestDiameter(D, v, goal)
%
%   Inputs
%     D    - Pinhole diameters (vector, increasing, m)
%     v    - Metric values at D (same size as D)
%     goal - 'max' (e.g. mtf50), 'min' (e.g. ee50), or 'firstmax': the
%            first local maximum, scanning from small to large D.  Use
%            'firstmax' for the on-axis gain, which has equal-height
%            maxima at 1, 3, 5, ... open Fresnel zones; Rayleigh's
%            criterion refers to the first one.
%
%   Outputs
%     Dbest - Diameter at the optimum (m).  A parabola is fit to the metric
%             vs. log(D) through the best sample and its two neighbors, so
%             the answer is not limited to the sweep grid.  NaN if the best
%             sample is at either end of the sweep (the optimum may lie
%             outside the range).
%     vBest - Metric value at Dbest (from the parabola)
%
%   See also pinhole.psfMetrics.

arguments
    D    (1,:) double {mustBePositive}
    v    (1,:) double
    goal (1,1) string {mustBeMember(goal, ["max", "min", "firstmax"])}
end

if numel(D) ~= numel(v)
    error('pinhole:bestDiameter:size', 'D and v must have the same length.');
end

switch goal
    case "max",  [~, k] = max(v);    % max ignores NaN
    case "min",  [~, k] = max(-v);
    case "firstmax"
        k = find(v(2:end-1) >= v(1:end-2) & v(2:end-1) > v(3:end), 1) + 1;
        if isempty(k), k = 1; end    % no interior maximum => NaN below
end

if k == 1 || k == numel(D) || any(isnan(v(k-1:k+1)))
    Dbest = NaN; vBest = NaN;
    return
end

x = log(D(k-1:k+1));
p = polyfit(x, v(k-1:k+1), 2);
xBest = -p(2) / (2 * p(1));
xBest = min(max(xBest, x(1)), x(3));   % stay within the bracket
Dbest = exp(xBest);
vBest = polyval(p, xBest);
end
