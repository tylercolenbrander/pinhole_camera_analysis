function [scene, info] = makeScene(name, fovDeg, opts)
%MAKESCENE Build one of the named test scenes used for rendering.
%
%   names         = pinhole.makeScene("list")
%   [scene, info] = pinhole.makeScene(name, fovDeg)
%   [scene, info] = pinhole.makeScene("image-file", fovDeg, ImageFile=f, Rows=384)
%
%   This is the single place where the rendering scenes are defined.  To
%   add a scene (v2: zone plate, HDR point sources, other natural images,
%   a 3-D scene), add a case here, add its name to NAMES; the app's scene
%   list follows automatically.
%
%   Inputs
%     name   - Scene name; one of pinhole.makeScene("list")
%     fovDeg - Horizontal field of view: the angle the scene subtends at
%              the pinhole (degrees)
%
%   Name-Value inputs (only for "image-file")
%     ImageFile - Path to an image file imread can read (required)
%     Rows      - Rows to resize the image to, keeping its aspect ratio
%                 (default 384, as for the zebra)
%
%   Outputs
%     scene - ISETCam scene
%     info  - Struct: description (text), edgeSlope (slope of the slanted
%             edge for an ISO 12233 measurement, NaN for other scenes)
%     names - (with "list") string array of the supported scenes
%
%   Scenes
%     "slanted-edge" - ISO 12233 slanted edge, 512 px, slope 8 (about 7 deg
%                      from vertical), equal-energy illuminant.  Used for
%                      the MTF50 cross-check.
%     "zebra"        - Natural image (ISETCam zebra.jpg), 384 rows, shown
%                      on the LCD-Apple display model at 100 cd/m^2.
%     "star-pattern" - Radial lines (16), 384 px, equal energy; shows
%                      blur in every orientation.
%     "image-file"   - A user's image (ImageFile), treated like the zebra:
%                      pixel values shown on the LCD-Apple display model at
%                      100 cd/m^2.  Grayscale images become RGB; indexed
%                      images (GIF) go through their color map; only the
%                      first frame of a multi-frame file is used; the
%                      alpha channel and any EXIF rotation are ignored.
%
%   See also pinhole.renderScene, sceneCreate, sceneFromFile.

arguments
    name   (1,1) string
    fovDeg double = []
    opts.ImageFile (1,1) string = ""
    opts.Rows (1,1) double {mustBePositive, mustBeInteger} = 384
end

NAMES = ["slanted-edge", "zebra", "star-pattern", "image-file"];

if name == "list"
    scene = NAMES;
    info  = struct();
    return
end
if ~ismember(name, NAMES)
    error('pinhole:makeScene:unknownScene', ...
        'Unknown scene "%s". Supported: %s.', name, strjoin(NAMES, ', '));
end
if ~(isscalar(fovDeg) && fovDeg > 0 && fovDeg < 180)
    error('pinhole:makeScene:fov', 'fovDeg must be a scalar in (0, 180) degrees.');
end

info.edgeSlope = NaN;
switch name
    case "slanted-edge"
        info.edgeSlope   = 8;
        info.description = 'ISO 12233 slanted edge (slope 8), equal-energy illuminant';
        scene = sceneCreate('slanted edge', 512, info.edgeSlope);
    case "zebra"
        info.description = 'Natural image (zebra.jpg) on an LCD display model';
        img = im2double(imread(fullfile(isetRootPath, 'data', 'images', 'rgb', 'zebra.jpg')));
        img = imresize(img, [384 NaN]);
        scene = sceneFromFile(img, 'rgb', 100, displayCreate('LCD-Apple'));
    case "star-pattern"
        info.description = 'Radial lines (16), equal energy';
        scene = sceneCreate('star pattern', 384, 'ee', 16);
    case "image-file"
        if opts.ImageFile == ""
            error('pinhole:makeScene:imageFile', ...
                'The "image-file" scene needs ImageFile, the path to an image.');
        end
        [~, base, ext] = fileparts(opts.ImageFile);
        info.description = sprintf('Image file %s%s on an LCD display model', base, ext);
        scene = sceneFromFile(readRGB(opts.ImageFile, opts.Rows), 'rgb', 100, ...
            displayCreate('LCD-Apple'));
end
scene = sceneSet(scene, 'fov', fovDeg);
end

function img = readRGB(file, rows)
%READRGB An image file as RGB doubles in [0, 1], resized to the given rows.
[img, map] = imread(file);          % first frame; alpha is a separate output
if ~isempty(map)
    img = ind2rgb(img, map);        % indexed (GIF, some PNG/BMP)
end
img = im2double(img);
if size(img, 3) == 1
    img = repmat(img, 1, 1, 3);     % grayscale
end
img = img(:, :, 1:3);
img = min(max(imresize(img, [rows NaN]), 0), 1);   % bicubic can overshoot
end
