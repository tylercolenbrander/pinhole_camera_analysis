function drawTheory(app, r)
%DRAWTHEORY Geometric blur and Airy diameter versus diameter.
%
%   app.drawTheory(r)    (private)
%
%   The closed forms are for a circular pinhole.  For another shape the
%   plot says so: they are a reference for a circle of the same D.
%
%   Input
%     r - Output of pinhole.api.theoryCurves, plotted unchanged
%
%   See also pinhole.api.theoryCurves, buildTheoryTab.

ax = app.TheoryAxes;
loglog(ax, r.diameters_um, r.geometricBlur_um, 'LineWidth', 1.5, ...
    'DisplayName', 'Geometric blur');
hold(ax, 'on');
loglog(ax, r.diameters_um, r.airyDiameter_um, '--', 'LineWidth', 1.5, ...
    'DisplayName', 'Airy diameter');
% Reference lines are named in the legend: xline labels do not render on
% log axes.
app.referenceLines(ax, r);
xline(ax, r.oneFresnelZone_um, '--', 'LineWidth', 1, 'DisplayName', ...
    sprintf('One Fresnel zone %.4g \\mum', r.oneFresnelZone_um));
if ~isempty(app.LastPsf)
    xline(ax, app.DiameterField.Value, '-', 'LineWidth', 1.5, ...
        'DisplayName', sprintf('This pinhole %.4g \\mum', app.DiameterField.Value));
end
hold(ax, 'off');
xlabel(ax, 'Pinhole diameter (\mum)'); ylabel(ax, 'Blur diameter (\mum)');
title(ax, sprintf('Closed-form blur of a circular pinhole at %g nm', r.theoryWavelength_nm));
if ~isempty(app.LastPsf) && app.LastPsf.shape.description ~= "Circle"
    subtitle(ax, "The " + app.LastPsf.shape.description + " has no closed form; " + ...
        "these curves are for a circle of the same D.", 'Interpreter', 'none');
else
    subtitle(ax, "");
end
legend(ax, 'Location', 'northwest'); grid(ax, 'on');
end
