function [scene, info] = makeScene(name, fovDeg)
%MAKESCENE Build one of the named test scenes used for rendering.
%
%   names         = pinhole.makeScene("list")
%   [scene, info] = pinhole.makeScene(name, fovDeg)
%
%   This is the single place where the rendering scenes are defined.  To
%   add a scene (v2: zone plate, HDR point sources, other natural images,
%   user-supplied images, a 3-D scene), add a case here, add its name to
%   NAMES, and add it to the SceneName literal in src/app/models.py.
%
%   Inputs
%     name   - Scene name; one of pinhole.makeScene("list")
%     fovDeg - Horizontal field of view: the angle the scene subtends at
%              the pinhole (degrees)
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
%
%   See also pinhole.renderScene, sceneCreate, sceneFromFile.

arguments
    name   (1,1) string
    fovDeg double = []
end

NAMES = ["slanted-edge", "zebra", "star-pattern"];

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
end
scene = sceneSet(scene, 'fov', fovDeg);
end
