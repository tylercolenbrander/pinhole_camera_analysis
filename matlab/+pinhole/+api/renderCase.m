function out = renderCase(p)
%RENDERCASE Render a test scene through one pinhole.
%
%   out = pinhole.api.renderCase(p)
%
%   Input struct p (SI units)
%     scene  - Scene name (pinhole.makeScene("list"))
%     fovDeg - Field of view of the scene at the pinhole (degrees)
%     D, L, dObj, shape - as in pinhole.api.psfCase
%
%   Output struct out
%     image         - Rendered optical image as sRGB, uint8 rows x cols x 3
%     sceneImage    - The scene itself (no pinhole blur), uint8
%     imageWidth    - Width of the rendered image on the image plane (m)
%     sceneWidth    - Width of the scene at the object distance (m);
%                     Inf when the object is at infinity
%     description   - Scene description
%     notes         - Sampling warnings from pinhole.renderScene (cellstr)
%     edgeMTF50     - Slanted-edge MTF50 (cyc/mm), ISO 12233, or NaN for
%                     other scenes
%     psfMTF50      - MTF50 of the luminance-weighted equal-energy PSF
%                     (cyc/mm) for comparison with edgeMTF50, or NaN
%
%   See also pinhole.renderScene, pinhole.makeScene, pinhole.edgeMTF50.

arguments
    p (1,1) struct
end

[scene, sInfo] = pinhole.makeScene(string(p.scene), p.fovDeg);
[oi, notes]    = pinhole.renderScene(scene, p.D, p.L, p.dObj, Shape=string(p.shape));

out.image      = toUint8(oiGet(oi, 'rgb'));
out.sceneImage = toUint8(sceneGet(scene, 'rgb'));
dxM            = oiGet(oi, 'sample spacing', 'm');
out.imageWidth = dxM(2) * oiGet(oi, 'cols');
out.sceneWidth = 2 * p.dObj * tand(p.fovDeg / 2);
out.description = sInfo.description;
out.notes      = cellstr(notes);

out.edgeMTF50 = NaN;
out.psfMTF50  = NaN;
if ~isnan(sInfo.edgeSlope)
    out.edgeMTF50 = pinhole.edgeMTF50(oi, sInfo.edgeSlope);
    [wvf, info]   = pinhole.createWvf(p.D, p.L, p.dObj, 400:25:700, Shape=string(p.shape));
    m = pinhole.psfMetrics(pinhole.broadbandPSF(wvf, 'EE'), info.dx, p.D);
    out.psfMTF50 = m.mtf50;
end
end

function u = toUint8(rgb)
%TOUINT8 Clip a [0,1] image and convert it to uint8.
u = uint8(round(255 * min(max(rgb, 0), 1)));
end
