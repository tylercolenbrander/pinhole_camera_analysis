%% s_nautilus  How large should the pinhole eye of Nautilus be?
%
% Nautilus has a lensless pinhole eye filled with seawater, about 8.7 mm
% deep, whose pupil it opens from about 0.4 to 2.8 mm as the light
% fades.  A wider pupil blurs the image but catches more light, and in
% dim light photon noise, not blur, limits what the eye can see.  For each
% light level this script finds the pupil diameter that lets a receptor
% see the finest grating above photon noise (Snyder 1977; Land & Nilsson,
% Animal Eyes), and compares it with the pupils Nautilus uses at the
% depths where it lives by day, and with its measured acuity.
%
% Several inputs are estimates, not Nautilus measurements; the script
% starts by printing where every value came from (pinhole.nautilus's
% basis lines) and how each estimate was made.  Most estimates only scale the photon count, so an error in one slides the curves
% along the light axis without changing their shape.  The script prints
% how far a factor of 2 in each of them moves the results.
%
% Light is in lit, log10 photons m^-2 s^-1 sr^-1 nm^-1 (Nilsson & Smolka
% 2021): starlit scenes are about 9 lit, sunlit about 18.
%
% Output: figures/nautilus-best-diameter.png
%         figures/nautilus-acuity-vs-diameter.png
%         figures/nautilus-best-diameter-variants.png
%
% See also pinhole.api.photonCase, pinhole.nautilus, pinhole.photonLimit,
% pinhole.pupilMTF.

%% Initialize
startup_pinhole;

%% Parameters
% The Nautilus values are the defaults of pinhole.api.photonCase.  Only
% the ranges and the grating are set here.
p = pinhole.nautilus();
pupil_um = p.pupilRange * 1e6;
range = {"DiameterMin_um", 40, "DiameterMax_um", 4000, "NDiameters", 25, ...
    "RadianceMin_lit", 8, "RadianceMax_lit", 19, "NRadiances", 23};
ideal     = {"Contrast", 1,   "Threshold", 1};   % full-contrast grating, 1 noise SD
realistic = {"Contrast", 0.3, "Threshold", 2};   % natural contrast, reliable detection

% Light of the drum experiment: white stripes of 17 cd/m^2 under cool
% white fluorescent tubes (Muntz & Raj 1984), as the 465 nm pigment
% absorbs it (CIE F2 spectrum).
[drumLit, drumInfo] = pinhole.lampLit(p.drumLuminance, p.drumLamp, p.wavelength);
typical_um = p.typicalPupil * 1e6;

%% Compute
fprintf('Nautilus: L = %.1f mm, n = %.2f, %d nm, pupil %.1f-%.1f mm\n', ...
    p.imageDistance*1e3, p.mediumIndex, p.wavelength, p.pupilRange*1e3);
fprintf('  receptor %.2f um (from %.0f per mm^2), pigment bandwidth %.1f nm\n', ...
    p.receptorDiameter*1e6, p.receptorDensity*1e-6, p.bandwidth);
fprintf('\nWhere the values come from (measured, calculated or estimate):\n');
for f = string(fieldnames(p.basis)).'
    fprintf('  %-22s %s\n', f, p.basis.(f));
end
base  = pinhole.api.photonCase(range{:}, ideal{:});
natural = pinhole.api.photonCase(range{:}, realistic{:});
air   = pinhole.api.photonCase(range{:}, ideal{:}, MediumIndex=1);
oval  = pinhole.api.photonCase(range{:}, ideal{:}, Shape="oval");

%% Best pupil at the daytime depths
fprintf('\nDaylight at the depths Nautilus uses by day (surface %.1f lit, Kd %.3f/m):\n', ...
    p.surfaceLit, p.attenuation);
for k = 1:size(base.depthRanges_m, 1)
    z = base.depthRanges_m(k, :);
    litZ = base.depthRanges_lit(k, :);
    fprintf('  %3.0f-%3.0f m: %4.1f-%4.1f lit; best pupil %s (C = 1, k = 1), %s (C = 0.3, k = 2)\n', ...
        z, litZ, rangeText(base, litZ), rangeText(natural, litZ));
end
fprintf('  Nautilus pupil: %.0f-%.0f um\n', pupil_um);

%% Acuity check (Muntz & Raj 1984: 5.5-11.25 degrees)
% Not a test: several inputs are estimates.  It shows whether the model
% lands in the right range.
% The lamp file should be CIE F2, whose color temperature is 4230 K.
fprintf('\nAcuity at the drum light (%.0f cd/m^2, %s, %.0f K: %.2f lit), minimum separable angle:\n', ...
    p.drumLuminance, p.drumLamp, spd2cct(drumInfo.wave_nm, drumInfo.energy), drumLit);
for c = {base, natural; "C = 1,   k = 1", "C = 0.3, k = 2"}
    out = c{1};
    a = angleAt(out, drumLit, [pupil_um(1) typical_um pupil_um(2)]);
    best = interpBest(out, drumLit, "minSeparableAngle_deg");
    fprintf(['  %s: %.1f deg (%.1f mm pupil), %.1f deg (typical %.0f mm), %.1f deg (%.1f mm); ' ...
        'best pupil %.1f deg\n'], c{2}, a(1), pupil_um(1)/1e3, a(2), typical_um/1e3, ...
        a(3), pupil_um(2)/1e3, best);
end
fprintf('  measured: %.2f-%.2f deg (Muntz & Raj estimate about 6.5 deg for a 1 mm pupil)\n', ...
    p.measuredAcuity);

%% Sensitivity to the estimates
% Photons per receptor N grow with efficiency x integration time x
% bandwidth x receptor area x radiance, and only k/(C sqrt(N)) matters, so
% a factor of 2 in efficiency or integration time is log10(2) = 0.30 lit.
% The surface radiance is a shift itself.  Kd moves the light at depth z
% by Kd z / ln(10); its range is the clear open ocean (0.017-0.033/m:
% pure seawater to "tenfold every 70 m").
kdRange = [0.017 0.033];
fprintf('\nA factor of 2 in an estimate moves the light by:\n');
fprintf('  efficiency (transduction), integration time: %.2f lit each\n', log10(2));
fprintf('  surface radiance: %.2f lit\n', log10(2));
fprintf('Attenuation Kd %.3f/m, against %.3f-%.3f/m:\n', p.attenuation, kdRange);
zMid = mean(base.depthRanges_m, 2);
for k = 1:numel(zMid)
    litZ = pinhole.depthRadiance(zMid(k), p.surfaceLit, [p.attenuation kdRange]);
    fprintf('  at %.0f m: %.1f lit (%.1f to %.1f); best pupil %s (%s to %s)\n', ...
        zMid(k), litZ, oneText(base, litZ(1)), oneText(base, litZ(2)), oneText(base, litZ(3)));
end

%% Figure: best pupil vs light
st = pinhole.plotStyle();
fig = figure('Color', 'w', 'Position', [100 100 780 500]);
ax = axes(fig); hold(ax, 'on');
yregion(ax, pupil_um(1), pupil_um(2), 'FaceColor', st.series(3, :), 'FaceAlpha', 0.12, ...
    'EdgeColor', 'none', 'DisplayName', 'Nautilus pupil range');
h1 = plot(ax, base.radiances_lit, base.best.diameter_um, '-o', 'Color', st.series(1, :), ...
    'LineWidth', st.lineWidth, 'MarkerFaceColor', st.series(1, :), 'DisplayName', 'C = 1, k = 1');
h2 = plot(ax, natural.radiances_lit, natural.best.diameter_um, '--s', 'Color', st.series(2, :), ...
    'LineWidth', st.lineWidth, 'MarkerFaceColor', st.series(2, :), 'DisplayName', 'C = 0.3, k = 2');
set(ax, 'YScale', 'log', 'FontSize', 11, 'XColor', st.text, 'YColor', st.text);
shadeDepths(ax, base, st);
xlabel(ax, 'Radiance (lit: log_{10} photons m^{-2} s^{-1} sr^{-1} nm^{-1})');
ylabel(ax, 'Best pupil diameter (\mum)');
title(ax, sprintf('Nautilus: the pupil that resolves the finest grating  (L = %.1f mm, water, %d nm)', ...
    p.imageDistance*1e3, p.wavelength), 'FontWeight', 'normal');
legend(ax, 'Location', 'northeast', 'Box', 'off');
grid(ax, 'on'); box(ax, 'off');
uistack([h1 h2], 'top');
pinhole.saveFigure(fig, 'nautilus-best-diameter');

%% Figure: acuity vs pupil at several light levels
fig = figure('Color', 'w', 'Position', [100 100 780 500]);
ax = axes(fig); hold(ax, 'on');
xregion(ax, pupil_um(1), pupil_um(2), 'FaceColor', st.series(3, :), 'FaceAlpha', 0.12, ...
    'EdgeColor', 'none', 'DisplayName', 'Nautilus pupil range');
yregion(ax, p.measuredAcuity(1), p.measuredAcuity(2), 'FaceColor', st.ref, 'FaceAlpha', 0.15, ...
    'EdgeColor', 'none', 'DisplayName', 'Measured acuity');
levels = [12 14 16 18];
for k = 1:numel(levels)
    [~, iR] = min(abs(base.radiances_lit - levels(k)));
    a = base.minSeparableAngle_deg(iR, :);
    a(~isfinite(a)) = NaN;
    plot(ax, base.diameters_um, a, ['-' st.markers{k}], 'Color', st.series(k, :), ...
        'LineWidth', st.lineWidth, 'MarkerFaceColor', st.series(k, :), ...
        'DisplayName', sprintf('%g lit', base.radiances_lit(iR)));
end
set(ax, 'XScale', 'log', 'YScale', 'log', 'FontSize', 11, 'XColor', st.text, 'YColor', st.text);
xlabel(ax, 'Pupil diameter (\mum)');
ylabel(ax, 'Minimum separable angle (deg); lower is sharper');
title(ax, 'Nautilus: finest grating seen above photon noise  (C = 1, k = 1)', 'FontWeight', 'normal');
legend(ax, 'Location', 'northwest', 'Box', 'off');
grid(ax, 'on'); box(ax, 'off');
pinhole.saveFigure(fig, 'nautilus-acuity-vs-diameter');

%% Figure: what matters (water vs air, oval vs circle)
fig = figure('Color', 'w', 'Position', [100 100 780 500]);
ax = axes(fig); hold(ax, 'on');
yregion(ax, pupil_um(1), pupil_um(2), 'FaceColor', st.series(3, :), 'FaceAlpha', 0.12, ...
    'EdgeColor', 'none', 'DisplayName', 'Nautilus pupil range');
variants = {base, "Circle in water (n = 1.34)"; air, "Circle in air (n = 1)"; ...
    oval, "Oval 2:1 in water (D = long axis)"};
for k = 1:size(variants, 1)
    out = variants{k, 1};
    plot(ax, out.radiances_lit, out.best.diameter_um, ['-' st.markers{k}], ...
        'Color', st.series(k, :), 'LineWidth', st.lineWidth, ...
        'MarkerFaceColor', st.series(k, :), 'DisplayName', variants{k, 2});
end
set(ax, 'YScale', 'log', 'FontSize', 11, 'XColor', st.text, 'YColor', st.text);
xlabel(ax, 'Radiance (lit)');
ylabel(ax, 'Best pupil diameter (\mum)');
title(ax, 'Nautilus: best pupil in water and air, circle and oval  (C = 1, k = 1)', ...
    'FontWeight', 'normal');
legend(ax, 'Location', 'northeast', 'Box', 'off');
grid(ax, 'on'); box(ax, 'off');
pinhole.saveFigure(fig, 'nautilus-best-diameter-variants');

%% Local functions

function shadeDepths(ax, out, st)
%SHADEDEPTHS Shade the light at each daytime depth range, labeled in m at the top.
yl = ylim(ax);
for k = 1:size(out.depthRanges_lit, 1)
    litZ = sort(out.depthRanges_lit(k, :));
    xregion(ax, litZ(1), litZ(2), 'FaceColor', st.series(4, :), 'FaceAlpha', 0.18, ...
        'EdgeColor', 'none', 'HandleVisibility', 'off');
    text(ax, mean(litZ), yl(2), sprintf('%g-%g m by day', out.depthRanges_m(k, :)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'Color', st.text, 'FontSize', 10);
end
ylim(ax, yl);
end

function v = interpBest(out, lit, field)
%INTERPBEST The best-pupil result at a light level (NaN outside the range).
y = out.best.(field);
ok = isfinite(y) & y > 0;
if nnz(ok) < 2
    v = NaN;
    return
end
v = exp(interp1(out.radiances_lit(ok), log(y(ok)), lit, 'linear', NaN));
end

function a = angleAt(out, lit, d_um)
%ANGLEAT Minimum separable angle at a light level and pupil diameters.
[R, Dg] = ndgrid(out.radiances_lit, log(out.diameters_um));
A = log(out.minSeparableAngle_deg);
A(~isfinite(A)) = NaN;
a = exp(interpn(R, Dg, A, lit * ones(size(d_um)), log(d_um)));
end

function s = oneText(out, lit)
%ONETEXT The best pupil at one light level, as text.  When it is not
%   inside the diameter range, says which side (from the nearest light level).
d = interpBest(out, lit, "diameter_um");
if ~isnan(d)
    s = sprintf('%.0f um', d);
    return
end
[~, iR] = min(abs(out.radiances_lit - lit));
[c, iD] = max(out.cutoff_cyc_per_deg(iR, :));
if c == 0
    s = 'nothing visible';
elseif iD == numel(out.diameters_um)
    s = sprintf('> %.0f um', out.diameters_um(end));
elseif iD == 1
    s = sprintf('< %.0f um', out.diameters_um(1));
else
    s = 'not found';
end
end

function s = rangeText(out, litZ)
%RANGETEXT The best pupil over a range of light levels, as text.
s = sprintf('%s to %s', oneText(out, max(litZ)), oneText(out, min(litZ)));
end
