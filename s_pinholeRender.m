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
% Outputs
%   figures/pinhole-render-psf-and-image.png
%   figures/pinhole-render-slanted-edge.png
%   Console table: MTF50 from the PSF vs from the slanted edge
%
% See also pinhole.renderScene, s_pinholeSweep, ISO12233.

%% Initialize
startup_pinhole;
ieInit;
repoDir = fileparts(mfilename('fullpath'));

%% Parameters
L    = 0.050;     % pinhole-to-image (m)
dObj = 1;         % object distance (m)
fov  = 16;        % scene field of view at the pinhole (deg); ~28 cm at 1 m.
                  % Wide enough for >= 32 pupil samples across the smallest pinhole.

resFile = fullfile(repoDir, 'results', 'sweep.mat');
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
% Slanted edge (equal-energy illuminant) for the MTF cross-check
% A near-vertical edge (about 7 deg), as ISO 12233 recommends.
edgeSlope = 8;
sceneEdge = sceneCreate('slanted edge', 512, edgeSlope);
sceneEdge = sceneSet(sceneEdge, 'fov', fov);

% A natural image for display
% (zebra stripes show resolution well; hats.jpg is posterized in the source)
img = im2double(imread(fullfile(isetRootPath, 'data', 'images', 'rgb', 'zebra.jpg')));
img = imresize(img, [384 NaN]);
sceneNat = sceneFromFile(img, 'rgb', 100, displayCreate('LCD-Apple'));
sceneNat = sceneSet(sceneNat, 'fov', fov);

%% Render
oiNat  = cell(1, numel(Dlist));
oiEdge = cell(1, numel(Dlist));
for ii = 1:numel(Dlist)
    oiNat{ii}  = pinhole.renderScene(sceneNat,  Dlist(ii), L, dObj);
    oiEdge{ii} = pinhole.renderScene(sceneEdge, Dlist(ii), L, dObj);
end

%% MTF50: PSF vs slanted edge
% The PSF value is for the luminance-weighted, equal-energy PSF, which
% matches the illuminance image of the equal-energy slanted edge.
mtfPSF  = zeros(size(Dlist));
mtfEdge = zeros(size(Dlist));
for ii = 1:numel(Dlist)
    [wvf, info] = pinhole.createWvf(Dlist(ii), L, dObj, 400:25:700);
    m = pinhole.psfMetrics(pinhole.broadbandPSF(wvf, 'EE'), info.dx, Dlist(ii));
    mtfPSF(ii) = m.mtf50;

    lum = oiGet(oiEdge{ii}, 'illuminance');
    sz  = size(lum);
    roi = lum(round(sz(1)*0.25):round(sz(1)*0.75), round(sz(2)*0.25):round(sz(2)*0.75));
    dxMM = oiGet(oiEdge{ii}, 'sample spacing', 'mm');
    r = ISO12233(repmat(roi, [1 1 3]), dxMM(1), [1 1 1]/3, 'none');
    % ISO12233 reports mtf50 on a fixed 0.2 cyc/mm grid, too coarse at
    % pinhole frequencies (~2 cyc/mm), so interpolate its luminance MTF.
    k = find(r.mtf(:, end) <= 0.5, 1);
    f50 = interp1(r.mtf(k-1:k, end), r.freq(k-1:k), 0.5);
    % ISO12233 measures frequency along the pixel rows, not along the
    % edge normal; divide by cos(edge angle) to get the frequency normal
    % to the edge.  (Checked: slopes 1.33, 4 and 8 then agree to 0.1%.)
    mtfEdge(ii) = f50 / cosd(atand(1/edgeSlope));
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
    [wvf, ~] = pinhole.createWvf(Dlist(ii), L, dObj, 550, NPixels=4096);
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
title(tl, sprintf('Pinhole PSF at 550 nm (top) and rendered image (bottom);  L = %.0f mm, object at %g m', ...
    L*1e3, dObj), 'FontSize', 12);
pinhole.saveFigure(fig, 'pinhole-render-psf-and-image');

%% Figure: slanted edge renderings
fig = figure('Color', 'w', 'Position', [100 100 1050 380]);
tl  = tiledlayout(fig, 1, numel(Dlist), 'TileSpacing', 'compact', 'Padding', 'compact');
for ii = 1:numel(Dlist)
    ax = nexttile(tl);
    imshow(oiGet(oiEdge{ii}, 'rgb'), 'Parent', ax);
    title(ax, sprintf('%s: D = %.0f \\mum  (edge MTF50 %.1f cyc/mm)', ...
        labels{ii}, Dlist(ii)*1e6, mtfEdge(ii)), 'FontWeight', 'normal');
end
pinhole.saveFigure(fig, 'pinhole-render-slanted-edge');
