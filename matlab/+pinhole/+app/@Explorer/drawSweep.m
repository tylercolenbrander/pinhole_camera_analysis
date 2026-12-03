function drawSweep(app, r)
%DRAWSWEEP MTF50 (average, along x, along y) and EE50 versus diameter.
%
%   app.drawSweep(r)    (private)
%
%   Input
%     r - Output of pinhole.api.sweepCase, plotted unchanged
%
%   See also pinhole.api.sweepCase, buildSweepTab.

ax = app.SweepMtfAxes;
semilogx(ax, r.diameters_um, r.mtf50_cyc_per_mm, 'o-', 'LineWidth', 1.5, ...
    'DisplayName', 'MTF50');
hold(ax, 'on');
semilogx(ax, r.diameters_um, r.mtf50x_cyc_per_mm, '--', 'LineWidth', 1, ...
    'DisplayName', 'MTF50 along x');
semilogx(ax, r.diameters_um, r.mtf50y_cyc_per_mm, ':', 'LineWidth', 1.5, ...
    'DisplayName', 'MTF50 along y');
hold(ax, 'off');
app.markDiameters(ax, r, r.best.mtf50_um, 'Best MTF50');
xlabel(ax, 'Pinhole diameter D (\mum)'); ylabel(ax, 'MTF50 (cyc/mm)');
title(ax, "Sharpness: MTF50 (higher is sharper), " + r.shape.description, ...
    'Interpreter', 'none');
grid(ax, 'on');

ax = app.SweepEeAxes;
semilogx(ax, r.diameters_um, r.ee50_um, 's-', 'LineWidth', 1.5, ...
    'DisplayName', 'EE50 diameter');
app.markDiameters(ax, r, r.best.ee50_um, 'Best EE50');
xlabel(ax, 'Pinhole diameter D (\mum)'); ylabel(ax, 'EE50 diameter (\mum)');
title(ax, 'Blur: 50% encircled energy (lower is sharper)'); grid(ax, 'on');
end
