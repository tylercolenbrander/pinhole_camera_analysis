function tests = test_shapes
%TEST_SHAPES Tests for non-circular pinholes: shapes, mask files, physics.
%
%   Run with:  make test TEST_NAME='test_shapes/*'
%
%   Expected values come from closed forms:
%     * Rectangle, Fraunhofer regime: OTF along x is the triangle
%       1 - f*lambda*L/w, so MTF50 along x is w/(2*lambda*L) (and h along
%       y); the peak of the unit-volume PSF is A/(lambda*L)^2.
%     * Off-center hole: the defocus phase (1/L + 1/dObj) tilts the wave
%       through a hole at offset s, so the spot lands at s*(1 + L/dObj).
%       Shapes are drawn as seen from behind the pinhole looking out at the
%       scene, the same view as the rendered image, so in the image the
%       spot appears rotated 180 degrees: a hole drawn top-left lands
%       bottom-right.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.L      = 0.050;     % m
tc.TestData.lambda = 550e-9;    % m
end

%% Built-in shapes

function testBuiltInShapesFitInsideTheCircle(tc)
names = setdiff(pinhole.aperture("list"), ["circle" "mask-file"], 'stable');
tc.verifyEqual(names, ["square" "slit-vertical" "bar-horizontal" "crescent" ...
    "u-shape" "w-shape" "two-pinholes" "oval"]);
for name = names
    ap = pinhole.aperture(name);
    n = size(ap.mask, 1);
    tc.verifyClass(ap.mask, 'logical');
    tc.verifySize(ap.mask, [n n]);
    [x, y] = pixelCenters(n);
    tc.verifyFalse(any(ap.mask(hypot(x, y) > 0.5), 'all'), name + " leaves the circle");
    tc.verifyEqual(ap.openFraction, mean(ap.mask, 'all'), 'RelTol', 1e-12);
    tc.verifyGreaterThan(ap.minWidthFraction, 0.05, name);
end
end

function testSlitAreaAndWidth(tc)
% The vertical slit is 0.2 D wide and 0.96 D tall.
ap = pinhole.aperture("slit-vertical");
tc.verifyEqual(ap.openFraction, 0.2 * 0.96, 'RelTol', 0.01);
tc.verifyEqual(ap.minWidthFraction, 0.2, 'RelTol', 0.02);
two = pinhole.aperture("two-pinholes");          % holes 0.3 D across
tc.verifyEqual(two.minWidthFraction, 0.3, 'RelTol', 0.02);
tc.verifyEqual(two.openFraction, 2 * pi * 0.15^2, 'RelTol', 0.01);
oval = pinhole.aperture("oval");                 % 0.96 D x 0.48 D ellipse (Nautilus)
tc.verifyEqual(oval.openFraction, pi * 0.48 * 0.24, 'RelTol', 0.01);
tc.verifyEqual(oval.minWidthFraction, 0.48, 'RelTol', 0.02);
end

function testCircleUsesIsetcamPupil(tc)
ap = pinhole.aperture("circle");
tc.verifyEmpty(ap.isetcamMask);                  % ISETCam's exact circular pupil
tc.verifyEqual(ap.openFraction, pi/4);
tc.verifyEqual(ap.minWidthFraction, 1);
end

%% Mask files

function testMaskFileRules(tc)
folder = scratchFolder(tc);
good = fullfile(folder, 'hole.png');
writeMask(good, drawMask(256, @(x, y) hypot(x + 0.25, y - 0.25) < 0.1));
ap = pinhole.aperture("mask-file", File=good);
tc.verifyEqual(ap.minWidthFraction, 0.2, 'RelTol', 0.05);
tc.verifyEqual(ap.openFraction, pi * 0.1^2, 'RelTol', 0.03);
tc.verifySubstring(ap.description, "hole.png");

gray = fullfile(folder, 'gray.png');              % gray rounds at 50%
imwrite(uint8(160 * drawMask(256, @(x, y) hypot(x, y) < 0.3)), gray);
tc.verifyEqual(mean(pinhole.aperture("mask-file", File=gray).mask, 'all'), ...
    pi * 0.3^2, 'RelTol', 0.03);

wide = fullfile(folder, 'wide.png');
writeMask(wide, true(256, 300));
small = fullfile(folder, 'small.png');
writeMask(small, drawMask(32, @(x, y) hypot(x, y) < 0.3));
black = fullfile(folder, 'black.png');
writeMask(black, false(256));
corner = fullfile(folder, 'corner.png');
writeMask(corner, drawMask(256, @(x, y) x > 0.4 & y > 0.4));
check = @(file, id) tc.verifyError(@() pinhole.aperture("mask-file", File=file), id);
check(wide,   'pinhole:aperture:notSquare');
check(small,  'pinhole:aperture:size');
check(black,  'pinhole:aperture:noOpening');
check(corner, 'pinhole:aperture:outsideCircle');
tc.verifyError(@() pinhole.aperture("mask-file"), 'pinhole:aperture:file');
end

function testCircleMaskFileMatchesBuiltIn(tc)
% A disk drawn in a PNG gives the built-in circle's numbers.
folder = scratchFolder(tc);
disk = fullfile(folder, 'disk.png');
writeMask(disk, drawMask(1024, @(x, y) hypot(x, y) < 0.5));
L = tc.TestData.L; D = 229e-6;
[w1, i1] = pinhole.createWvf(D, L, Inf, 550);
[w2, i2] = pinhole.createWvf(D, L, Inf, 550, Shape="mask-file", ShapeFile=disk);
m1 = pinhole.psfMetrics(wvfGet(w1, 'psf'), i1.dx, D, OpenArea=i1.openArea);
m2 = pinhole.psfMetrics(wvfGet(w2, 'psf'), i2.dx, D, OpenArea=i2.openArea);
tc.verifyEqual(m2.mtf50, m1.mtf50, 'RelTol', 0.02);
tc.verifyEqual(m2.peakGain, m1.peakGain, 'RelTol', 0.03);
end

%% Physics of non-circular pinholes

function testRectangleFraunhoferMtfAndPeak(tc)
% D = 40 um: the slit (w = 8 um, h = 38.4 um) has Fresnel number << 1.
L = tc.TestData.L; lambda = tc.TestData.lambda; D = 40e-6;
w = 0.2 * D; h = 0.96 * D; A = w * h;
[wvf, info] = pinhole.createWvf(D, L, Inf, 550, Shape="slit-vertical", PupilSamples=256);
m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, D, OpenArea=info.openArea);
tc.verifyEqual(info.openArea, A, 'RelTol', 0.01);
tc.verifyEqual(m.mtf50x, w / (2*lambda*L) * 1e-3, 'RelTol', 0.04);   % cyc/mm
tc.verifyEqual(m.mtf50y, h / (2*lambda*L) * 1e-3, 'RelTol', 0.04);
tc.verifyEqual(m.peakNorm, A / (lambda*L)^2, 'RelTol', 0.05);
tc.verifyEqual(m.peakGain, (A / (lambda*L))^2, 'RelTol', 0.05);
end

function testSlitMatchesDefocusedSlitOtf(tc)
% Beyond the Fraunhofer limit: a rectangle's OTF separates, and along one
% axis it is (1 - s/w) sinc(s (w - s)/(lambda Leff)) at shift s = lambda L f
% (paraxial, any Fresnel number).
L = tc.TestData.L; lambda = tc.TestData.lambda;
for c = [500e-6 Inf; 500e-6 0.25; 1000e-6 1]'
    D = c(1); dObj = c(2);
    Leff = 1 / (1/L + 1/dObj);
    [wvf, info] = pinhole.createWvf(D, L, dObj, 550, Shape="slit-vertical");
    m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, D, OpenArea=info.openArea);
    label = sprintf('D = %g um, dObj = %g m', D*1e6, dObj);
    tc.verifyEqual(m.mtf50x, slitMtf50(0.2*D, lambda, L, Leff), 'RelTol', 0.04, label);
    tc.verifyEqual(m.mtf50y, slitMtf50(0.96*D, lambda, L, Leff), 'RelTol', 0.04, label);
end
end

function testOffsetHoleMovesThePsf(tc)
% Hole drawn top-left at s = (-0.25, +0.25) D: the PSF centroid is at
% (+0.25, +0.25) D * (1 + L/dObj), right and down in the image.
folder = scratchFolder(tc);
file = fullfile(folder, 'offset.png');
writeMask(file, drawMask(512, @(x, y) hypot(x + 0.25, y - 0.25) < 0.1));
L = tc.TestData.L; D = 1500e-6;
for dObj = [Inf 0.5]
    [wvf, info] = pinhole.createWvf(D, L, dObj, 550, Shape="mask-file", ShapeFile=file);
    [right, down] = centroid(wvfGet(wvf, 'psf'), info.dx);
    expected = 0.25 * D * (1 + L/dObj);
    tc.verifyEqual([right down], [expected expected], 'RelTol', 0.03, ...
        sprintf('dObj = %g m', dObj));
end
end

function testRenderKeepsTheShape(tc)
% The same rule through ISETCam's oiCompute (pinhole.renderScene): a
% point in the middle of the scene lands right and down of the middle.
folder = scratchFolder(tc);
file = fullfile(folder, 'offset.png');
writeMask(file, drawMask(512, @(x, y) hypot(x + 0.25, y - 0.25) < 0.1));
L = tc.TestData.L; D = 600e-6;
% 257 pixels over 7.3 degrees: 25 um per pixel, so the pinhole fits inside
% the pupil grid at 400 nm (renderScene warns otherwise).
scene = pointScene(257, 7.3);
oi = tc.verifyWarningFree(@() pinhole.renderScene(scene, D, L, Inf, ...
    Shape="mask-file", ShapeFile=file));
% Centroid within 1.2 mm of the middle: the render pads the scene with its
% mean, and the shifted blur drags that padding into one edge.
lum = oiGet(oi, 'illuminance');
c = (size(lum, 1) + 1) / 2; k = c-48:c+48;
lum = lum(k, k) - min(lum(:));
dx = oiGet(oi, 'sample spacing', 'm');
[right, down] = centroid(lum, dx(2));
tc.verifyEqual([right down], [0.25 0.25] * D, 'RelTol', 0.05);
end

function testRenderWarnsWhenThePinholeOverflowsTheGrid(tc)
% 129 pixels over 10 degrees (68 um per pixel) cannot hold a 1.5 mm
% pinhole: oiCompute would squeeze the pupil into its grid.
scene = pointScene(129, 10);
tc.verifyWarning(@() pinhole.renderScene(scene, 1500e-6, tc.TestData.L, Inf), ...
    'pinhole:renderScene:gridSampling');
end

%% Helpers

function f50 = slitMtf50(w, lambda, L, Leff)
%SLITMTF50 MTF50 (cycles/mm) of a slit of width w with defocus, closed form.
x = @(s) s .* (w - s) / (lambda * Leff);
mtf = @(f) abs((1 - lambda*L*f/w) .* sincPi(x(lambda*L*f)));
f = linspace(0, w / (lambda * L), 20001);
k = find(mtf(f) <= 0.5, 1);
f50 = fzero(@(q) mtf(q) - 0.5, f([k-1 k])) * 1e-3;
end

function y = sincPi(x)
%SINCPI sin(pi x)/(pi x), with sinc(0) = 1 (base MATLAB has none).
y = ones(size(x));
nz = x ~= 0;
y(nz) = sin(pi * x(nz)) ./ (pi * x(nz));
end

function scene = pointScene(n, fovDeg)
%POINTSCENE A black n x n scene (n odd) with a 3 x 3 white point at its center.
img = zeros(n, n, 3);
c = (n + 1) / 2;
img(c-1:c+1, c-1:c+1, :) = 1;
scene = sceneFromFile(img, 'rgb', 100, displayCreate('LCD-Apple'));
scene = sceneSet(scene, 'fov', fovDeg);
end

function [x, y] = pixelCenters(n)
%PIXELCENTERS Pixel centers in units of D: x right, y up, origin centered.
[c, r] = meshgrid(1:n);
x = (c - (n + 1)/2) / n;
y = ((n + 1)/2 - r) / n;
end

function mask = drawMask(n, inside)
%DRAWMASK An n x n logical mask from a function of (x, y) in units of D.
[x, y] = pixelCenters(n);
mask = inside(x, y);
end

function writeMask(file, mask)
%WRITEMASK Save a mask as a black-and-white image.
imwrite(mask, file);
end

function [right, down] = centroid(img, dx)
%CENTROID Centroid of an image (m) from its center: right and down.
img = double(img);
n = size(img);
c = floor(n / 2) + 1;
[cols, rows] = meshgrid((1:n(2)) - c(2), (1:n(1)) - c(1));
total = sum(img(:));
right = sum(img(:) .* cols(:)) / total * dx;
down  = sum(img(:) .* rows(:)) / total * dx;
end
