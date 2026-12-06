function ap = aperture(shape, opts)
%APERTURE A pinhole shape: its mask, open area and narrowest opening.
%
%   names  = pinhole.aperture("list")
%   labels = pinhole.aperture("labels")
%   ap     = pinhole.aperture(shape)
%   ap    = pinhole.aperture("mask-file", File=path)
%
%   This is the single place where pinhole shapes are defined.  Every shape
%   lives in a square whose side is the pinhole size D, and must fit inside
%   the circle that touches the square's edges (diameter D): D is the
%   diameter of the circle that encloses the shape.  ISETCam stretches the
%   mask over that square (wvfComputePupilFunction) and zeros everything
%   outside the circle, so the circle is a hard limit, not a convention.
%
%   Orientation: shapes are drawn as seen from behind the pinhole, looking
%   out at the scene (the view of the rendered image), top up.  In the
%   image, the blur of a point is the shape rotated by 180 degrees.
%
%   To add a built-in shape, add a case to insideShape below (a test of
%   whether a point (x, y), in units of D, is open) and its name to
%   BUILT_IN; the app's shape list follows automatically.
%
%   Inputs
%     shape - One of pinhole.aperture("list")
%
%   Name-Value inputs
%     File  - For "mask-file": a black-and-white image (PNG, BMP or TIFF),
%             square, 64 to 4096 pixels per side, white = open.  Gray is
%             rounded at 50%; a transparent pixel counts as black.  Every
%             white pixel must be inside the circle that touches the edges.
%
%   Output struct ap
%     name             - The shape name
%     description      - Text for the app (the file name for "mask-file")
%     mask             - Logical square image of the shape, row 1 at the top
%                        (for display)
%     isetcamMask      - The mask for wvfCompute(..., 'aperture', m), or []
%                        for ISETCam's own circular pupil (the circle)
%     openFraction     - Open area / D^2
%     minWidthFraction - Width of the narrowest opening / D: twice the
%                        radius of the largest circle that fits inside it
%     names            - (with "list") string array of the supported shapes,
%                        the identifiers inputs take ("slit-vertical")
%     labels           - (with "labels") the same shapes as shown to people,
%                        first letter capital ("Slit-vertical"), in the
%                        same order
%
%   Errors: pinhole:aperture:unknownShape, :file, :notSquare, :size,
%   :noOpening, :outsideCircle.
%
%   See also pinhole.createWvf, wvfCompute, bwdist.

arguments
    shape (1,1) string
    opts.File (1,1) string = ""
end

BUILT_IN = ["circle" "square" "slit-vertical" "bar-horizontal" "crescent" ...
    "u-shape" "w-shape" "two-pinholes" "oval"];
SHAPES = [BUILT_IN "mask-file"];
N_BUILT_IN = 1024;              % mask samples per side for the built-in shapes
FILE_SIDE = [64 4096];          % allowed pixels per side for a mask file

if shape == "list"
    ap = SHAPES;
    return
end
if shape == "labels"
    ap = arrayfun(@label, SHAPES);
    return
end
if ~ismember(shape, SHAPES)
    error('pinhole:aperture:unknownShape', ...
        'Unknown pinhole shape "%s". Supported: %s.', shape, strjoin(SHAPES, ', '));
end

ap.name = shape;
switch shape
    case "circle"
        [x, y] = pixelCenters(N_BUILT_IN);
        ap.description = label(shape);
        ap.mask = hypot(x, y) < 0.5;
        ap.isetcamMask = [];            % ISETCam's exact circular pupil
        ap.openFraction = pi / 4;
        ap.minWidthFraction = 1;
        return
    case "mask-file"
        ap.mask = readMaskFile(opts.File, FILE_SIDE);
        [~, base, ext] = fileparts(opts.File);
        ap.description = "Shape file " + base + ext;
    otherwise
        [x, y] = pixelCenters(N_BUILT_IN);
        ap.mask = insideShape(shape, x, y);
        ap.description = label(shape);
end
ap.isetcamMask = double(ap.mask);
ap.openFraction = mean(ap.mask, 'all');
ap.minWidthFraction = narrowestOpening(ap.mask);
end

% -------------------------------------------------------------------------
function text = label(shape)
%LABEL A shape name as shown to people: first letter capital.
text = upper(extractBefore(shape, 2)) + extractAfter(shape, 1);
end

% -------------------------------------------------------------------------
function inside = insideShape(shape, x, y)
%INSIDESHAPE Which points (x right, y up, units of D) are open.
switch shape
    case "square"           % side 0.7 D
        inside = abs(x) < 0.35 & abs(y) < 0.35;
    case "slit-vertical"    % 0.2 D wide, 0.96 D tall (cat, snake)
        inside = abs(x) < 0.1 & abs(y) < 0.48;
    case "bar-horizontal"   % 0.96 D wide, 0.2 D tall (goat, sheep)
        inside = abs(x) < 0.48 & abs(y) < 0.1;
    case "crescent"         % open to the left (rays)
        inside = hypot(x, y) < 0.48 & hypot(x - 0.15, y) >= 0.40;
    case "u-shape"          % half ring 0.2 D thick with two short arms
        r = hypot(x, y);
        ring = r > 0.25 & r < 0.45 & y <= 0;
        arms = y > 0 & y < 0.2 & abs(x) > 0.25 & abs(x) < 0.45;
        inside = ring | arms;
    case "w-shape"          % a W of strokes 0.12 D thick (cuttlefish)
        corners = [-0.38 0.18; -0.19 -0.2; 0 0.1; 0.19 -0.2; 0.38 0.18];
        inside = distanceToPolyline(x, y, corners) < 0.06;
    case "two-pinholes"     % two holes 0.3 D across, centers 0.6 D apart
        inside = hypot(abs(x) - 0.3, y) < 0.15;
    case "oval"             % ellipse 0.96 D wide, 0.48 D tall (Nautilus, about 2:1)
        inside = (x / 0.48).^2 + (y / 0.24).^2 < 1;
end
end

function d = distanceToPolyline(x, y, corners)
%DISTANCETOPOLYLINE Distance from each point to the polyline through corners.
d = inf(size(x));
for k = 1:size(corners, 1) - 1
    a = corners(k, :); b = corners(k + 1, :);
    ab = b - a;
    t = ((x - a(1)) * ab(1) + (y - a(2)) * ab(2)) / sum(ab.^2);
    t = min(max(t, 0), 1);
    d = min(d, hypot(x - (a(1) + t * ab(1)), y - (a(2) + t * ab(2))));
end
end

function [x, y] = pixelCenters(n)
%PIXELCENTERS Pixel centers in units of D: x right, y up, origin centered.
[c, r] = meshgrid(1:n);
x = (c - (n + 1)/2) / n;
y = ((n + 1)/2 - r) / n;
end

function w = narrowestOpening(mask)
%NARROWESTOPENING Width of the narrowest opening, as a fraction of the side.
%   For each separate opening, twice the radius of the largest circle that
%   fits inside it; the smallest over all openings.
dist = double(bwdist(~mask));
cc = bwconncomp(mask);
widths = cellfun(@(idx) 2 * max(dist(idx)) - 1, cc.PixelIdxList);
w = min(widths) / size(mask, 1);
end

function mask = readMaskFile(file, side)
%READMASKFILE Read and check a black-and-white shape image.
if file == ""
    error('pinhole:aperture:file', ...
        'The "mask-file" shape needs File, the path to a black-and-white image.');
end
[img, map, alpha] = imread(file);
if ~isempty(map)
    img = ind2rgb(img, map);
end
img = im2double(img);
if size(img, 3) >= 3
    img = rgb2gray(img(:, :, 1:3));
end
if ~isempty(alpha)
    img = img .* im2double(alpha);      % transparent counts as black
end
[rows, cols] = size(img);
if rows ~= cols
    error('pinhole:aperture:notSquare', ...
        'The shape image must be square (it is %d x %d pixels).', rows, cols);
end
if rows < side(1) || rows > side(2)
    error('pinhole:aperture:size', ...
        'The shape image must be %d to %d pixels per side (it is %d).', ...
        side(1), side(2), rows);
end
mask = img >= 0.5;
if ~any(mask, 'all')
    error('pinhole:aperture:noOpening', ...
        'The shape image has no white (open) pixels.');
end
[x, y] = pixelCenters(rows);
outside = nnz(mask & hypot(x, y) > 0.5);
if outside > 0
    error('pinhole:aperture:outsideCircle', ...
        ['%d white pixels lie outside the circle that touches the edges of ' ...
        'the square. Shrink the shape or add a black margin so that it fits ' ...
        'inside that circle.'], outside);
end
end
