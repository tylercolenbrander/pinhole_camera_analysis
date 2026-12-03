function f50 = edgeMTF50(oi, edgeSlope)
%EDGEMTF50 MTF50 of a rendered slanted edge, measured with ISO 12233.
%
%   f50 = pinhole.edgeMTF50(oi, edgeSlope)
%
%   Inputs
%     oi        - Optical image of an ISETCam slanted-edge scene
%                 (pinhole.renderScene of pinhole.makeScene("slanted-edge"))
%     edgeSlope - Slope used to create the edge (sceneCreate 'slanted edge')
%
%   Output
%     f50 - Spatial frequency (cycles/mm on the image plane), measured
%           normal to the edge, where the luminance (illuminance) MTF
%           falls to 0.5.  NaN if it never does.
%
%   Two corrections to ISETCam's ISO12233 (see WORKLOG.md, Rendering
%   checks): its mtf50 is quantized to a 0.2 cyc/mm grid, so the crossing
%   is interpolated from the returned MTF; and it measures frequency along
%   the pixel rows, so the result is divided by cos(edge angle).
%
%   See also ISO12233, pinhole.psfMetrics.

arguments
    oi        (1,1) struct
    edgeSlope (1,1) double {mustBePositive}
end

lum  = oiGet(oi, 'illuminance');
sz   = size(lum);
roi  = lum(round(sz(1)*0.25):round(sz(1)*0.75), round(sz(2)*0.25):round(sz(2)*0.75));
dxMM = oiGet(oi, 'sample spacing', 'mm');
r    = ISO12233(repmat(roi, [1 1 3]), dxMM(1), [1 1 1]/3, 'none');

k = find(r.mtf(:, end) <= 0.5, 1);
if isempty(k) || k == 1
    f50 = NaN;
    return
end
f50 = interp1(r.mtf(k-1:k, end), r.freq(k-1:k), 0.5);
f50 = f50 / cosd(atand(1/edgeSlope));
end
