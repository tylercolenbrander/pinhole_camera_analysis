function mask = aperture(shape, wvf)
%APERTURE Pupil (aperture) mask for a named pinhole shape.
%
%   names = pinhole.aperture("list")
%   mask  = pinhole.aperture(shape, wvf)
%
%   This is the single place where pinhole shapes are defined.  To add a
%   shape (v2: slits, bars, W/U-shaped and crescent pupils, several
%   pinholes), add a case here that builds a matrix in [0,1] on the pupil
%   sample grid of wvf (wvfGet(wvf,'spatial samples') per side, spanning
%   wvfGet(wvf,'pupil plane size','mm')), add its name to SHAPES, and add it
%   to the Shape literal in src/app/models.py.  wvfAperture can build
%   polygons and rectangles on that grid.
%
%   Inputs
%     shape - Shape name; one of pinhole.aperture("list")
%     wvf   - ISETCam wavefront struct, set up but not yet computed
%             (pinhole.createWvf with Compute=false); defines the grid
%
%   Output
%     mask  - Aperture matrix for wvfCompute(wvf,'aperture',mask), or []
%             to use ISETCam's own circular pupil, whose diameter is the
%             wvf calc pupil size (the pinhole diameter D).
%     names - (with "list") string array of the supported shapes
%
%   See also pinhole.createWvf, wvfCompute, wvfAperture.

arguments
    shape (1,1) string
    wvf   = []   %#ok<INUSA> used by future (v2) shapes to read the pupil grid
end

SHAPES = "circle";

if shape == "list"
    mask = SHAPES;
    return
end
if ~ismember(shape, SHAPES)
    error('pinhole:aperture:unknownShape', ...
        'Unknown pinhole shape "%s". Supported: %s.', shape, strjoin(SHAPES, ', '));
end

switch shape
    case "circle"
        mask = [];   % ISETCam's circular pupil of diameter D
end
end
