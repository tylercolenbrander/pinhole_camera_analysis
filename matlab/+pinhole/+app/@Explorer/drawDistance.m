function drawDistance(app, r)
%DRAWDISTANCE Best diameter against object distance (added to earlier runs),
%and MTF50 against diameter at each distance (this run only).
%
%   app.drawDistance(r)    (private)
%
%   Input
%     r - Output of pinhole.api.bestVsDistanceCase, plotted unchanged
%
%   The left plot keeps the curves of earlier runs (one per shape), so
%   shapes can be compared, and shows the circle's closed-form crossover
%   for this run only.  Clear (clearDistance) empties both plots.
%
%   See also pinhole.api.bestVsDistanceCase, buildDistanceTab, clearDistance.

ax = app.DistanceBestAxes;
delete(findobj(ax, 'Tag', 'crossover'));            % the reference of the last run
hold(ax, 'on');
plot(ax, r.vergence_per_m, r.best.mtf50_um, 'o-', 'LineWidth', 1.5, ...
    'Tag', 'best', 'DisplayName', r.shape.description);
plot(ax, r.vergence_per_m, r.crossover_um, ':', 'Color', [0.55 0.55 0.55], ...
    'LineWidth', 2, 'Tag', 'crossover', ...                % gray reads in both themes
    'DisplayName', sprintf('Circle: 9.3.3 crossover (%g nm)', r.theoryWavelength_nm));
hold(ax, 'off');
legend(ax, 'Location', 'best', 'Interpreter', 'none');
xlabel(ax, 'Object vergence 1/d (1/m); 0 = object at infinity');
ylabel(ax, 'Best pinhole diameter D (\mum)');
title(ax, 'Best D (highest MTF50) against object distance');
grid(ax, 'on');

ax = app.DistanceMtfAxes;
cla(ax);
hold(ax, 'on');
for k = 1:numel(r.objectDistances_m)
    plot(ax, r.diameters_um, r.mtf50_cyc_per_mm(k, :), '.-', 'LineWidth', 1.2, ...
        'DisplayName', distanceLabel(r.objectDistances_m(k)));
end
hold(ax, 'off');
ax.XScale = 'log';
legend(ax, 'Location', 'best');
xlabel(ax, 'Pinhole diameter D (\mum)'); ylabel(ax, 'MTF50 (cyc/mm)');
title(ax, "MTF50 at each object distance, " + r.shape.description, 'Interpreter', 'none');
grid(ax, 'on');
end

function label = distanceLabel(d)
%DISTANCELABEL A returned distance as legend text ("0.316 m", "infinity").
if isinf(d)
    label = "infinity";
else
    label = sprintf('%.3g m', d);
end
end
