%% s_pinholeSweep  Best pinhole diameter vs object distance and wavelength
%
% Full analysis for the FISE Section 9.3.3 project "Pinhole camera: what
% is the best pinhole size?".
%
% The pinhole-to-image distance L is fixed (it sets the magnification).
% We sweep the pinhole diameter at several object distances, compute the
% PSF with ISETCam's wavefront optics (geometric blur and diffraction in one
% calculation, see pinhole.createWvf), and measure sharpness three ways:
%
%   MTF50     - frequency where the MTF falls to 0.5 (headline metric)
%   EE50      - diameter holding 50% of the PSF energy (PSF width)
%   axialGain - on-axis point-image irradiance (Rayleigh's criterion)
%
% The best diameters are compared with the Section 9.3.3 crossover
% (geometric blur = Airy disk) and with Lord Rayleigh's d = 1.9*sqrt(lambda*L).
%
% Parameters, including the pinhole shape, come from pinholeParameters.m.
% For a shape other than the circle (make figures SHAPE=...), every output
% name gets the shape added (p.tag), e.g. results/bestDiameters-slit-vertical.csv,
% and the table and an extra figure report MTF50 along x and y.
%
% Outputs (inside this repository)
%   results/sweep<tag>.mat            - full results struct (git-ignored)
%   results/bestDiameters<tag>.csv    - table of best diameters
%   figures/pinhole-*<tag>.png        - summary figures
%
% Runtime: about 10 minutes (200 wavefront calculations at 13 wavelengths).
%
% See also pinhole.sweep, s_pinholeTheory, s_pinholeRender, fise_pinholeBestSize.

%% Initialize
startup_pinhole;
ieInit;
repoDir = fileparts(fileparts(mfilename('fullpath')));   % repository root (this script is in matlab/)

%% Parameters (see pinholeParameters.m)
p    = pinholeParameters();
L    = p.L;            % pinhole-to-image (m)
D    = p.sweepD;       % pinhole diameters (m)
dObj = p.dObj;         % object distances (m)
monoWaves = p.monoWaves;
sources   = p.sources;
isCircle  = p.tag == "";
shapeNote = "";
if ~isCircle
    shapeNote = "  [" + replace(p.aperture.description, "_", "\_") + "]";   % TeX titles
end
fprintf('Shape: %s\n', p.aperture.description);

% Set recompute = true to rerun the PSF calculations.  Otherwise a saved
% results/sweep.mat with the same parameters is reused, and only the
% best-diameter step (pinhole.findBest) is repeated.
recompute = false;

%% Run the sweep (or reuse saved results)
resFile = fullfile(repoDir, 'results', "sweep" + p.tag + ".mat");
canReuse = false;
if ~recompute && isfile(resFile)
    S = load(resFile, 'res');
    sameShape = isfield(S.res, 'shape') && S.res.shape == p.shape && ...
        (p.shape ~= "mask-file" || (isfield(S.res, 'shapeMask') && ...
        isequal(S.res.shapeMask, p.aperture.mask)));
    canReuse = isequal(S.res.D, D) && S.res.L == L && isequal(S.res.dObj, dObj) && ...
        isequal(S.res.monoWaves, monoWaves) && isequal(S.res.sources, sources) && sameShape;
end
if canReuse
    fprintf('Reusing %s\n', resFile);
    res = pinhole.findBest(S.res);
else
    res = pinhole.sweep(D, L, dObj, MonoWaves=monoWaves, Sources=sources, ...
        Shape=p.shape, ShapeFile=p.shapeFile, PupilSamples=p.pupilSamples);
    if p.shape == "mask-file"
        res.shapeMask = p.aperture.mask;    % to notice a changed drawing next time
    end
end

if ~isfolder(fullfile(repoDir, 'results')), mkdir(fullfile(repoDir, 'results')); end
save(resFile, 'res');

%% Table of best diameters
% One row per (object distance, spectrum).  Diameters in microns, L in mm.
% For a shape other than the circle, also the best D for MTF50 along x and y.
rows = {};
xyRows = [];
for iO = 1:numel(dObj)
    for iW = 1:numel(monoWaves)
        t = pinhole.theory(1, L, dObj(iO), monoWaves(iW));
        rows(end+1, :) = {dObj(iO), sprintf('%d nm', monoWaves(iW)), ...
            res.best.mono.mtf50(iO, iW), res.best.mono.ee50(iO, iW), ...
            res.best.mono.axialGain(iO, iW), t.crossoverD, t.rayleighD, t.peakGainD}; %#ok<SAGROW>
        if ~isCircle, xyRows(end+1, :) = [res.best.mono.mtf50x(iO, iW), res.best.mono.mtf50y(iO, iW)]; end %#ok<SAGROW>
    end
    for iS = 1:numel(sources)
        % Theory columns use 555 nm, the peak of the luminosity function
        t = pinhole.theory(1, L, dObj(iO), 555);
        rows(end+1, :) = {dObj(iO), sources{iS}, ...
            res.best.broad.mtf50(iO, iS), res.best.broad.ee50(iO, iS), ...
            res.best.broad.axialGain(iO, iS), t.crossoverD, t.rayleighD, t.peakGainD}; %#ok<SAGROW>
        if ~isCircle, xyRows(end+1, :) = [res.best.broad.mtf50x(iO, iS), res.best.broad.mtf50y(iO, iS)]; end %#ok<SAGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'dObj_m', 'spectrum', 'bestMTF50_um', ...
    'bestEE50_um', 'bestAxial_um', 'crossover_um', 'rayleigh_um', 'fresnelZone_um'});
umCols = 3:8;
for c = umCols, T{:, c} = round(T{:, c} * 1e6, 1); end
T = addvars(T, repmat(L * 1e3, height(T), 1), 'Before', 1, 'NewVariableNames', 'L_mm');
if ~isCircle
    T.bestMTF50x_um = round(xyRows(:, 1) * 1e6, 1);
    T.bestMTF50y_um = round(xyRows(:, 2) * 1e6, 1);
end
disp(T);
writetable(T, fullfile(repoDir, 'results', "bestDiameters" + p.tag + ".csv"));

%% Figure: MTF50 vs diameter at each object distance (550 nm)
st = pinhole.plotStyle();
iW = find(monoWaves == 550);
fig = figure('Color', 'w', 'Position', [100 100 760 480]);
ax = axes(fig); hold(ax, 'on');
labels = arrayfun(@distanceLabel, dObj, 'UniformOutput', false);
h = gobjects(numel(dObj), 1);
for iO = 1:numel(dObj)
    h(iO) = plot(ax, D*1e6, res.mono.mtf50(:, iO, iW), '-', ...
        'Color', st.series(iO,:), 'LineWidth', st.lineWidth, ...
        'Marker', st.markers{iO}, 'MarkerSize', 5, ...
        'MarkerFaceColor', 'w', 'MarkerIndices', 1:3:numel(D));
    t = pinhole.theory(1, L, dObj(iO), 550);
    xline(ax, t.crossoverD*1e6, ':', 'Color', st.series(iO,:), 'LineWidth', 1.5, ...
        'HandleVisibility', 'off');
    plot(ax, res.best.mono.mtf50(iO, iW)*1e6, ...
        interp1(D, res.mono.mtf50(:, iO, iW), res.best.mono.mtf50(iO, iW)), ...
        st.markers{iO}, 'MarkerSize', st.markerSize+2, 'LineWidth', 1.5, ...
        'MarkerFaceColor', st.series(iO,:), 'MarkerEdgeColor', 'w', ...
        'HandleVisibility', 'off');
end
t = pinhole.theory(1, L, Inf, 550);
xline(ax, t.rayleighD*1e6, '--', 'Rayleigh 1.9\surd(\lambdaL)', 'Color', st.ref, ...
    'LineWidth', 1.5, 'LabelVerticalAlignment', 'top', 'HandleVisibility', 'off');
set(ax, 'XScale', 'log', 'Box', 'off', 'TickDir', 'out', 'FontSize', 11, ...
    'XGrid', 'on', 'YGrid', 'on', 'GridAlpha', 0.12, 'XColor', st.text, 'YColor', st.text);
xlabel(ax, 'Pinhole diameter (\mum)');
ylabel(ax, 'MTF50 (cycles/mm on the image plane)');
title(ax, sprintf('Sharpness vs pinhole size  (L = %.0f mm, \\lambda = 550 nm)%s', L*1e3, shapeNote), ...
    'FontWeight', 'normal');
lg = legend(ax, h, labels, 'Location', 'northeast', 'Box', 'off');
title(lg, 'Object distance');
subtitle(ax, 'Large markers: best diameter.  Dotted lines: Section 9.3.3 crossover.', ...
    'FontSize', 9, 'Color', st.ref);
xlim(ax, [min(D) max(D)]*1e6);
pinhole.saveFigure(fig, "pinhole-mtf50-vs-diameter" + p.tag);

%% Figure: best diameter vs object vergence (550 nm)
% The x-axis is 1/dObj (diopters) so that an object at infinity sits at 0.
fig = figure('Color', 'w', 'Position', [100 100 760 480]);
ax = axes(fig); hold(ax, 'on');
vergence = 1 ./ dObj;
vFine = linspace(0, max(vergence), 200);
tFine = pinhole.theory(1, L, 1 ./ max(vFine, eps), 550);
plot(ax, vFine, tFine.crossoverD*1e6, ':', 'Color', st.ref, 'LineWidth', 2);
plot(ax, vFine, tFine.peakGainD*1e6, '-.', 'Color', st.ref, 'LineWidth', 1.5);
plot(ax, vFine, tFine.rayleighD*ones(size(vFine))*1e6, '--', 'Color', st.ref, 'LineWidth', 1.5);
plot(ax, vergence, res.best.mono.mtf50(:, iW)*1e6, '-o', 'Color', st.series(1,:), ...
    'LineWidth', st.lineWidth, 'MarkerSize', st.markerSize, 'MarkerFaceColor', st.series(1,:));
plot(ax, vergence, res.best.mono.ee50(:, iW)*1e6, '-s', 'Color', st.series(2,:), ...
    'LineWidth', st.lineWidth, 'MarkerSize', st.markerSize, 'MarkerFaceColor', st.series(2,:));
plot(ax, vergence, res.best.mono.axialGain(:, iW)*1e6, '-^', 'Color', st.series(3,:), ...
    'LineWidth', st.lineWidth, 'MarkerSize', st.markerSize, 'MarkerFaceColor', st.series(3,:));
set(ax, 'Box', 'off', 'TickDir', 'out', 'FontSize', 11, 'XGrid', 'on', 'YGrid', 'on', ...
    'GridAlpha', 0.12, 'XColor', st.text, 'YColor', st.text);
[vSorted, order] = sort(vergence);
xticks(ax, vSorted);
xticklabels(ax, labels(order));
xlabel(ax, 'Object distance (axis spaced by 1/distance)');
ylabel(ax, 'Best pinhole diameter (\mum)');
title(ax, sprintf('Best pinhole size vs object distance  (L = %.0f mm, \\lambda = 550 nm)%s', L*1e3, shapeNote), ...
    'FontWeight', 'normal');
legend(ax, {'Crossover, 9.3.3', 'One Fresnel zone, 2\surd(\lambdaL_{eff})', ...
    'Rayleigh, 1.9\surd(\lambdaL)', 'Best MTF50', 'Best EE50', 'Brightest point (on axis)'}, ...
    'Location', 'northeast', 'Box', 'off', 'NumColumns', 2);
ylim(ax, [0 1.25*max(tFine.peakGainD)*1e6]);
pinhole.saveFigure(fig, "pinhole-best-vs-distance" + p.tag);

%% Figure: best diameter vs wavelength, with broadband results
fig = figure('Color', 'w', 'Position', [100 100 760 480]);
ax = axes(fig); hold(ax, 'on');
wFine = linspace(430, 670, 100);
h = gobjects(numel(dObj), 1);
for iO = 1:numel(dObj)
    % sqrt(lambda) scaling anchored at the 550 nm result
    b550 = res.best.mono.mtf50(iO, iW);
    plot(ax, wFine, b550*sqrt(wFine/550)*1e6, ':', 'Color', st.series(iO,:), ...
        'LineWidth', 1.2, 'HandleVisibility', 'off');
    h(iO) = plot(ax, monoWaves, res.best.mono.mtf50(iO, :)*1e6, st.markers{iO}, ...
        'Color', st.series(iO,:), 'MarkerSize', st.markerSize, 'LineWidth', 1.5, ...
        'MarkerFaceColor', st.series(iO,:));
    % Broadband: plot at 555 nm (EE) and 575 nm (tungsten) with open markers
    plot(ax, 555, res.best.broad.mtf50(iO, 1)*1e6, st.markers{iO}, 'Color', st.series(iO,:), ...
        'MarkerSize', st.markerSize+3, 'LineWidth', 2, 'MarkerFaceColor', 'w', ...
        'HandleVisibility', 'off');
end
set(ax, 'Box', 'off', 'TickDir', 'out', 'FontSize', 11, 'XGrid', 'on', 'YGrid', 'on', ...
    'GridAlpha', 0.12, 'XColor', st.text, 'YColor', st.text);
xlabel(ax, 'Wavelength (nm)');
ylabel(ax, 'Best pinhole diameter for MTF50 (\mum)');
title(ax, 'Best size grows as \surd\lambda;  open markers: white light (equal energy)' + shapeNote, ...
    'FontWeight', 'normal');
lg = legend(ax, h, labels, 'Location', 'northwest', 'Box', 'off');
title(lg, 'Object distance');
xlim(ax, [430 670]);
pinhole.saveFigure(fig, "pinhole-best-vs-wavelength" + p.tag);

%% Figure (shapes only): MTF50 along x and y vs diameter (550 nm)
% A slit or bar resolves lines differently in the two directions.
if ~isCircle
    fig = figure('Color', 'w', 'Position', [100 100 760 480]);
    ax = axes(fig); hold(ax, 'on');
    iO = numel(dObj);                           % the farthest object distance
    plot(ax, D*1e6, res.mono.mtf50(:, iO, iW), '-', 'Color', st.series(1,:), ...
        'LineWidth', st.lineWidth);
    plot(ax, D*1e6, res.mono.mtf50x(:, iO, iW), '--', 'Color', st.series(2,:), ...
        'LineWidth', st.lineWidth);
    plot(ax, D*1e6, res.mono.mtf50y(:, iO, iW), ':', 'Color', st.series(3,:), ...
        'LineWidth', st.lineWidth);
    set(ax, 'XScale', 'log', 'Box', 'off', 'TickDir', 'out', 'FontSize', 11, ...
        'XGrid', 'on', 'YGrid', 'on', 'GridAlpha', 0.12, 'XColor', st.text, 'YColor', st.text);
    xlabel(ax, 'Pinhole size D, diameter of the enclosing circle (mum)');
    ylabel(ax, 'MTF50 (cycles/mm on the image plane)');
    title(ax, sprintf('MTF50 by direction, object at %s  (L = %.0f mm, 550 nm)%s', ...
        distanceLabel(dObj(iO)), L*1e3, shapeNote), 'FontWeight', 'normal');
    legend(ax, {'Average over orientations', 'Along x (vertical lines)', ...
        'Along y (horizontal lines)'}, 'Location', 'northeast', 'Box', 'off');
    xlim(ax, [min(D) max(D)]*1e6);
    pinhole.saveFigure(fig, "pinhole-mtf50-xy-vs-diameter" + p.tag);
end

%% Local functions
function s = distanceLabel(d)
%DISTANCELABEL Text label for an object distance in meters.
if isinf(d), s = '\infty'; else, s = sprintf('%g m', d); end
end
