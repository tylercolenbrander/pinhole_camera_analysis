function drawPsf(app, r)
%DRAWPSF The PSF image, the MTF curves, the shape and the metrics text.
%
%   app.drawPsf(r)    (private)
%
%   Input
%     r - Output of pinhole.api.psfCase, plotted unchanged
%
%   See also pinhole.api.psfCase, buildPsfTab.

imagesc(app.PsfAxes, r.psf.x_um, r.psf.x_um, r.psf.image);
axis(app.PsfAxes, 'image');
colormap(app.PsfAxes, gray);
xlabel(app.PsfAxes, 'x (\mum)'); ylabel(app.PsfAxes, 'y (\mum)');
title(app.PsfAxes, 'PSF (peak = 1)');

ax = app.MtfAxes;
h = plot(ax, r.mtf.freq_cyc_per_mm, r.mtf.values, 'LineWidth', 1.5, ...
    'DisplayName', 'Average over orientations');
hold(ax, 'on');
h(2) = plot(ax, r.mtf.freq_cyc_per_mm, r.mtf.valuesX, '--', 'LineWidth', 1, ...
    'DisplayName', 'Along x (vertical lines)');
h(3) = plot(ax, r.mtf.freq_cyc_per_mm, r.mtf.valuesY, ':', 'LineWidth', 1.5, ...
    'DisplayName', 'Along y (horizontal lines)');
% Reference lines keep visible handles, so the next plot clears them; the
% legend names only the three curves.
yline(ax, 0.5, ':');
if isfinite(r.metrics.mtf50_cyc_per_mm)
    xline(ax, r.metrics.mtf50_cyc_per_mm, '--', 'MTF50');
end
hold(ax, 'off');
xlabel(ax, 'Spatial frequency (cyc/mm)'); ylabel(ax, 'MTF');
title(ax, 'MTF');
legend(ax, h, 'Location', 'northeast'); grid(ax, 'on');

s = r.shape;
ax = app.ShapeAxes;
imagesc(ax, s.x_um, s.x_um, s.image);
colormap(ax, gray);
hold(ax, 'on');
plot(ax, s.circleX_um, s.circleY_um, '--', 'Color', [0.85 0.33 0.1]);
hold(ax, 'off');
axis(ax, 'image');
clim(ax, [0 1]);
title(ax, s.description, 'Interpreter', 'none');
subtitle(ax, 'as seen from behind; dashed: D', 'FontSize', 9);

m = r.metrics; t = r.theory; p = r.sampling;
app.MetricsText.Value = [
    sprintf("MTF50            %.4g cyc/mm", m.mtf50_cyc_per_mm)
    sprintf("  along x        %.4g cyc/mm", m.mtf50x_cyc_per_mm)
    sprintf("  along y        %.4g cyc/mm", m.mtf50y_cyc_per_mm)
    sprintf("EE50 diameter    %.4g um", m.ee50_um)
    sprintf("Peak gain        %.4g", m.peakGain)
    sprintf("On-axis gain     %.4g", m.axialGain)
    ""
    sprintf("Open area        %.4g um^2", s.openArea_um2)
    sprintf("Equal-area diam. %.4g um", s.equalAreaDiameter_um)
    sprintf("Narrowest open.  %.4g um", s.minOpening_um)
    ""
    sprintf("Theory (circle) at %g nm:", t.wavelength_nm)
    sprintf("Geometric blur   %.4g um", t.geometricBlur_um)
    sprintf("Airy diameter    %.4g um", t.airyDiameter_um)
    sprintf("9.3.3 crossover  %.4g um", t.crossover_um)
    sprintf("Rayleigh rule    %.4g um", t.rayleigh_um)
    sprintf("One Fresnel zone %.4g um", t.oneFresnelZone_um)
    sprintf("Fresnel number   %.4g", t.fresnelNumber)
    sprintf("Leff             %.4g mm", t.effectiveDistance_mm)
    sprintf("Defocus          %.4g diopters", p.defocus_diopters)
    ""
    sprintf("Grid %d, dx %.3g um, %.0f samples across", ...
        p.nPixels, p.dx_um, p.pupilSamples)
    ];
end
