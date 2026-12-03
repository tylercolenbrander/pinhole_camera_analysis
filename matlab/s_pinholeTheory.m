%% s_pinholeTheory  Closed-form pinhole blur: the Section 9.3.3 crossover
%
% Extends fise_diffraction (ISETFise) in two ways:
%   1. The object may be at a finite distance dObj.  The geometric blur
%      is then the shadow of the pinhole cast by a point source,
%      D*(1 + L/dObj), which is larger than D.
%   2. The crossover diameter is compared with Lord Rayleigh's rule,
%      d = 1.9*sqrt(lambda*L), and with the "one Fresnel zone" diameter
%      2*sqrt(lambda*Leff) that maximizes the on-axis brightness.
%
% Only formulas are used here (pinhole.theory); see s_pinholeSweep for
% the wavefront (image-formation) calculation.
%
% Output: figures/pinhole-blur-theory.png
%
% See also fise_diffraction, pinhole.theory, s_pinholeSweep.

%% Initialize
startup_pinhole;

%% Parameters (see pinholeParameters.m)
% The closed forms are for a circular pinhole, so this script ignores the
% shape and writes the same figure for every shape.
p      = pinholeParameters();
L      = p.L;            % pinhole-to-image (m)
waveNM = p.theoryWave;   % nm
D      = p.theoryD;      % m
dObj   = p.dObj;         % m

%% Crossover diameters
% Geometric blur D*(1 + L/dObj) equals the Airy diameter 2.44*lambda*L/D at
% D = sqrt(2.44*lambda*L / (1 + L/dObj)).  At infinity this is
% 1.56*sqrt(lambda*L), about 18% smaller than Rayleigh's 1.9*sqrt(lambda*L).
tInf = pinhole.theory(1, L, Inf, waveNM);
fprintf('L = %.0f mm, lambda = %d nm\n', L*1e3, waveNM);
fprintf('  sqrt(lambda*L)            = %6.1f um\n', sqrt(waveNM*1e-9*L)*1e6);
fprintf('  Rayleigh 1.9 sqrt(lam L)  = %6.1f um\n', tInf.rayleighD*1e6);
for d = dObj
    t = pinhole.theory(1, L, d, waveNM);
    fprintf('  dObj = %5g m: crossover = %6.1f um, one Fresnel zone = %6.1f um\n', ...
        d, t.crossoverD*1e6, t.peakGainD*1e6);
end

%% Figure: blur diameter vs pinhole diameter
st  = pinhole.plotStyle();
fig = figure('Color', 'w', 'Position', [100 100 760 480]);
ax  = axes(fig); hold(ax, 'on');

t = pinhole.theory(D, L, Inf, waveNM);
hAiry = plot(ax, D*1e6, t.airyDiam*1e6, '-', 'Color', st.text, 'LineWidth', st.lineWidth);

h = gobjects(numel(dObj), 1);
labels = cell(numel(dObj), 1);
for iO = 1:numel(dObj)
    t = pinhole.theory(D, L, dObj(iO), waveNM);
    h(iO) = plot(ax, D*1e6, t.geomBlur*1e6, '--', 'Color', st.series(iO,:), ...
        'LineWidth', st.lineWidth);
    tc = pinhole.theory(t.crossoverD(1), L, dObj(iO), waveNM);
    plot(ax, tc.crossoverD*1e6, tc.geomBlur*1e6, st.markers{iO}, ...
        'MarkerSize', st.markerSize, 'MarkerFaceColor', st.series(iO,:), ...
        'MarkerEdgeColor', 'w', 'LineWidth', 1, 'HandleVisibility', 'off');
    if isinf(dObj(iO)), labels{iO} = 'Geometric, \infty';
    else, labels{iO} = sprintf('Geometric, %g m', dObj(iO)); end
end
hRay = xline(ax, tInf.rayleighD*1e6, ':', 'Color', st.ref, 'LineWidth', 1.5);

set(ax, 'XScale', 'log', 'YScale', 'log', 'Box', 'off', 'TickDir', 'out', ...
    'FontSize', 11, 'XGrid', 'on', 'YGrid', 'on', 'GridAlpha', 0.12, ...
    'XColor', st.text, 'YColor', st.text);
xlabel(ax, 'Pinhole diameter (\mum)');
ylabel(ax, 'Blur diameter on the image plane (\mum)');
title(ax, sprintf('Diffraction vs geometric blur  (L = %.0f mm, \\lambda = %d nm)', ...
    L*1e3, waveNM), 'FontWeight', 'normal');
legend(ax, [hAiry; h; hRay], [{'Airy disk, 2.44\lambdaL/D'}; labels; {'Rayleigh, 1.9\surd(\lambdaL)'}], ...
    'Location', 'north', 'Box', 'off', 'NumColumns', 2);
axis(ax, [min(D)*1e6 max(D)*1e6 30 5000]);   % microns
pinhole.saveFigure(fig, 'pinhole-blur-theory');
