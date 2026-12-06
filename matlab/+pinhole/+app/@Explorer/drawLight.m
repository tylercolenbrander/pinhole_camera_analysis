function drawLight(app, r)
%DRAWLIGHT Finest visible grating against diameter (one curve per light
%level), and the best diameter against light.
%
%   app.drawLight(r)    (private)
%
%   Input
%     r - Output of pinhole.api.photonCase, plotted unchanged
%
%   Shaded for reference, from pinhole.api.init().nautilus: the Nautilus
%   pupil range, its measured acuity, and (from r) the light at its
%   daytime depths.  Curves leave gaps where nothing is visible (Inf) or
%   the best diameter is not inside the range (NaN).
%
%   See also pinhole.api.photonCase, buildLightTab.

n = app.Info.nautilus;
shade = [0.55 0.55 0.55];                       % gray reads in both themes

ax = app.LightAngleAxes;
cla(ax);
colororder(ax, parula(numel(r.radiances_lit) + 1));   % dark to bright light, in order
hold(ax, 'on');
xregion(ax, n.PupilRange_um(1), n.PupilRange_um(2), 'FaceColor', [0 0.6 0.5], ...
    'FaceAlpha', 0.12, 'DisplayName', 'Nautilus pupil range');
yregion(ax, n.MeasuredAcuity_deg(1), n.MeasuredAcuity_deg(2), 'FaceColor', shade, ...
    'FaceAlpha', 0.2, 'DisplayName', 'Nautilus measured acuity');
for k = 1:numel(r.radiances_lit)
    plot(ax, r.diameters_um, r.minSeparableAngle_deg(k, :), '.-', 'LineWidth', 1.2, ...
        'Tag', 'angle', 'UserData', k, 'DisplayName', sprintf('%.3g lit', r.radiances_lit(k)));
end
hold(ax, 'off');
ax.XScale = 'log'; ax.YScale = 'log';
legend(ax, 'Location', 'eastoutside');
xlabel(ax, 'Pinhole diameter D (\mum)');
ylabel(ax, 'Minimum separable angle (deg)');
title(ax, sprintf('Finest grating seen, C = %g, k = %g', r.contrast, r.threshold));
grid(ax, 'on');

ax = app.LightBestAxes;
cla(ax);
hold(ax, 'on');
yregion(ax, n.PupilRange_um(1), n.PupilRange_um(2), 'FaceColor', [0 0.6 0.5], ...
    'FaceAlpha', 0.12, 'DisplayName', 'Nautilus pupil range');
for k = 1:size(r.depthRanges_lit, 1)      % each row [top bottom]: the bottom is darker
    xregion(ax, r.depthRanges_lit(k, 2), r.depthRanges_lit(k, 1), ...
        'FaceColor', [0.95 0.65 0], 'FaceAlpha', 0.2, 'Tag', 'depth', ...
        'DisplayName', sprintf('%g-%g m by day', r.depthRanges_m(k, :)));
end
plot(ax, r.radiances_lit, r.best.diameter_um, 'o-', 'LineWidth', 1.5, ...
    'Tag', 'best', 'DisplayName', "Best D, " + r.shape.description);
hold(ax, 'off');
ax.YScale = 'log';
legend(ax, 'Location', 'best', 'Interpreter', 'none');
xlabel(ax, 'Radiance (lit: log_{10} photons m^{-2} s^{-1} sr^{-1} nm^{-1})');
ylabel(ax, 'Best pinhole diameter D (\mum)');
title(ax, 'Best D (finest visible grating) against light');
grid(ax, 'on');
end
