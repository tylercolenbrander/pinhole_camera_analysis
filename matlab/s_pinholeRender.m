%% s_pinholeRender  Images through pinholes that are too small, best and too large
%
% Renders scenes through the pinhole with ISETCam's oiCompute
% (pinhole.renderScene) for three pinhole diameters at one object
% distance, and cross-checks the PSF-based MTF50 against the slanted-edge
% (ISO 12233) MTF50 measured on the rendered optical image.
%
% If results/sweep.mat exists (run s_pinholeSweep first), the "best"
% diameter is the white-light MTF50 optimum from the sweep; otherwise
% the Section 9.3.3 crossover is used.
%
% The parameters and the pinhole shape come from pinholeParameters.m (make
% figures SHAPE=...); for a shape other than the circle the output names get
% the shape added, and the edge MTF50 is compared with the PSF MTF50 along x
% (a near-vertical edge measures horizontal frequencies).
%
% Outputs
%   figures/pinhole-render-psf-and-image<tag>.png
%   figures/pinhole-render-slanted-edge<tag>.png
%   Console table: MTF50 from the PSF vs from the slanted edge
%
% See also pinhole.renderScene, s_pinholeSweep, ISO12233.

%% Initialize
startup_pinhole;
ieInit;
repoDir = fileparts(fileparts(mfilename('fullpath')));   % repository root (this script is in matlab/)

%% Parameters (see pinholeParameters.m)
p    = pinholeParameters();
L    = p.L;            % pinhole-to-image (m)
dObj = p.renderDObj;   % object distance (m)
fov  = p.renderFov;    % scene field of view at the pinhole (deg); ~28 cm at 1 m.
                       % Wide enough for >= 32 pupil samples across the smallest pinhole.
shapeArgs = {'Shape', p.shape, 'ShapeFile', p.shapeFile};
isCircle  = p.tag == "";
shapeNote = "";
if ~isCircle
    shapeNote = ";  " + replace(p.aperture.description, "_", "\_");   % TeX title
end
fprintf('Shape: %s\n', p.aperture.description);

resFile = fullfile(repoDir, 'results', "sweep" + p.tag + ".mat");
if isfile(resFile)
    S = load(resFile, 'res');
    iO = find(S.res.dObj == dObj, 1);
    Dbest = S.res.best.broad.mtf50(iO, strcmp(S.res.sources, 'EE'));
    bestSource = 'white-light MTF50 optimum (s_pinholeSweep)';
else
    t = pinhole.theory(1, L, dObj, 555);
    Dbest = t.crossoverD;
    bestSource = 'Section 9.3.3 crossover (run s_pinholeSweep for the MTF50 optimum)';
end
Dlist  = Dbest * [1/3 1 3];
labels = {'Too small', 'Best', 'Too large'};
fprintf('Best diameter %.0f um from the %s\n', Dbest*1e6, bestSource);

%% Scenes
% Slanted edge (equal-energy illuminant) for the MTF cross-check.
% A near-vertical edge (slope 8, about 7 deg), as ISO 12233 recommends.
[sceneEdge, edgeInfo] = pinhole.makeScene("slanted-edge", fov);
edgeSlope = edgeInfo.edgeSlope;

% A natural image for display
% (zebra stripes show resolution well; hats.jpg is posterized in the source)
sceneNat = pinhole.makeScene("zebra", fov);

%% Render
oiNat  = cell(1, numel(Dlist));
oiEdge = cell(1, numel(Dlist));
for ii = 1:numel(Dlist)
    oiNat{ii}  = pinhole.renderScene(sceneNat,  Dlist(ii), L, dObj, shapeArgs{:});
    oiEdge{ii} = pinhole.renderScene(sceneEdge, Dlist(ii), L, dObj, shapeArgs{:});
end

%% MTF50: PSF vs slanted edge
% The PSF value is for the luminance-weighted, equal-energy PSF, which
% matches the illuminance image of the equal-energy slanted edge.
mtfPSF  = zeros(size(Dlist));
mtfEdge = zeros(size(Dlist));
for ii = 1:numel(Dlist)
    [wvf, info] = pinhole.createWvf(Dlist(ii), L, dObj, 400:25:700, Aperture=p.aperture);
    m = pinhole.psfMetrics(pinhole.broadbandPSF(wvf, 'EE'), info.dx, Dlist(ii), ...
        OpenArea=info.openArea);
    if isCircle
        mtfPSF(ii) = m.mtf50;
    else
        mtfPSF(ii) = m.mtf50x;     % the edge is near-vertical: horizontal frequencies
    end
    % ISO 12233 with the grid-interpolation and edge-angle corrections
    % (checked: slopes 1.33, 4 and 8 then agree to 0.1%).
    mtfEdge(ii) = pinhole.edgeMTF50(oiEdge{ii}, edgeSlope);
end
T = table(round(Dlist'*1e6), mtfPSF', mtfEdge', 'VariableNames', ...
    {'D_um', 'MTF50_PSF_cyc_per_mm', 'MTF50_slantedEdge_cyc_per_mm'});
disp(T);

%% Figure: PSF (top) and rendered image (bottom) for each diameter
fig = figure('Color', 'w', 'Position', [100 100 1050 700]);
tl  = tiledlayout(fig, 2, numel(Dlist), 'TileSpacing', 'compact', 'Padding', 'compact');
psfHalfWidthUM = 600;
for ii = 1:numel(Dlist)
    % Finer PSF grid for display only (metrics use the defaults).
    [wvf, ~] = pinhole.createWvf(Dlist(ii), L, dObj, 550, NPixels=4096, Aperture=p.aperture);
    psf = wvfGet(wvf, 'psf');
    x   = wvfGet(wvf, 'psf support', 'um');
    ax  = nexttile(tl, ii);
    imagesc(ax, x, x, psf / max(psf(:)));
    axis(ax, 'image'); colormap(ax, gray);
    xlim(ax, psfHalfWidthUM*[-1 1]); ylim(ax, psfHalfWidthUM*[-1 1]);
    title(ax, sprintf('%s: D = %.0f \\mum', labels{ii}, Dlist(ii)*1e6), 'FontWeight', 'normal');
    xlabel(ax, '\mum'); set(ax, 'TickDir', 'out', 'FontSize', 10);

    ax = nexttile(tl, numel(Dlist) + ii);
    imshow(oiGet(oiNat{ii}, 'rgb'), 'Parent', ax);
    title(ax, sprintf('MTF50 = %.1f cyc/mm', mtfPSF(ii)), 'FontWeight', 'normal');
end
title(tl, sprintf('Pinhole PSF at 550 nm (top) and rendered image (bottom);  L = %.0f mm, object at %g m%s', ...
    L*1e3, dObj, shapeNote), 'FontSize', 12);
pinhole.saveFigure(fig, "pinhole-render-psf-and-image" + p.tag);

%% Figure: slanted edge renderings
fig = figure('Color', 'w', 'Position', [100 100 1050 380]);
tl  = tiledlayout(fig, 1, numel(Dlist), 'TileSpacing', 'compact', 'Padding', 'compact');
for ii = 1:numel(Dlist)
    ax = nexttile(tl);
    imshow(oiGet(oiEdge{ii}, 'rgb'), 'Parent', ax);
    title(ax, sprintf('%s: D = %.0f \\mum  (edge MTF50 %.1f cyc/mm)', ...
        labels{ii}, Dlist(ii)*1e6, mtfEdge(ii)), 'FontWeight', 'normal');
end
pinhole.saveFigure(fig, "pinhole-render-slanted-edge" + p.tag);
