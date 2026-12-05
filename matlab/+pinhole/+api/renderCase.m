function out = renderCase(opts)
%RENDERCASE Render a test scene through one pinhole.
%
%   out = pinhole.api.renderCase(Name=Value)
%
%   Part of the backend boundary the app calls: display units in and out.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     Scene            - One of pinhole.makeScene("list"). Default "slanted-edge".
%                        "image-file" renders the image named by ImageFile.
%     FieldOfView_deg  - Angle the scene subtends at the pinhole. Default 16.
%     ImageFile        - Path to an image (JPEG, PNG, TIFF, BMP or GIF; see
%                        limits()), required when Scene is "image-file" and
%                        ignored otherwise.  Its pixel values are treated as
%                        an LCD display at 100 cd/m^2, like the zebra.
%     ImageRows        - Rows the image is resized to, keeping its aspect
%                        ratio (one of limits().ImageRows). Default 384.
%                        Used only with "image-file".
%     Diameter_um, ImageDistance_mm, ObjectDistance_m, Shape, ShapeFile -
%                        as in pinhole.api.psfCase
%     MediumIndex      - Must be 1 (air). ISETCam sets the image size from
%                        the focal length, so the reduced-distance trick
%                        pinhole.createWvf uses for water would shrink the
%                        image; rendering in water is not supported.
%
%   Output struct out
%     image          - Rendered optical image, sRGB uint8 rows x cols x 3
%     imageX_mm, imageY_mm - [first last] image-plane coordinates of the
%                      image's columns and rows (mm), centered on the axis
%     imageWidth_mm  - Width of the rendered image on the image plane
%     sceneImage     - The scene itself (no pinhole blur), uint8
%     sceneWidth_m   - Width of the scene at the object distance; Inf when
%                      the object is at infinity
%     description    - Scene description
%     notes          - Sampling warnings from pinhole.renderScene (string)
%     edgeMTF50_cyc_per_mm - Slanted-edge MTF50 (ISO 12233), NaN for other
%                      scenes
%     psfMTF50_cyc_per_mm  - MTF50 of the luminance-weighted equal-energy
%                      PSF, for comparison with the edge value, or NaN
%     oi             - The ISETCam optical image, for oiWindow
%     shape          - The pinhole shape, ready to plot (see shapeDisplay)
%
%   Errors: pinhole:api:outOfRange, :invalidChoice, :invalidInput (no
%   ImageFile for "image-file"), :fileNotFound, :unsupportedFile,
%   :unreadableImage, :shapeSampling, and pinhole:aperture:* for a
%   shape file that breaks the rules.
%
%   See also pinhole.renderScene, pinhole.makeScene, pinhole.edgeMTF50.

arguments
    opts.Scene            (1,1) string = "slanted-edge"
    opts.FieldOfView_deg  (1,1) double {mustBeWithin(opts.FieldOfView_deg, "FieldOfView_deg")} = 16
    opts.Diameter_um      (1,1) double {mustBeWithin(opts.Diameter_um, "Diameter_um")} = 229
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = 50
    opts.ObjectDistance_m (1,1) double {mustBeWithin(opts.ObjectDistance_m, "ObjectDistance_m")} = Inf
    opts.Shape            (1,1) string = "circle"
    opts.ImageRows        (1,1) double = 384
    opts.ImageFile        (1,1) string {mustBeImageFile} = ""
    opts.ShapeFile        (1,1) string {mustBeMaskFile} = ""
    opts.MediumIndex      (1,1) double {mustBeWithin(opts.MediumIndex, "MediumIndex")} = 1
end
if opts.MediumIndex ~= 1
    error('pinhole:api:invalidInput', ['Rendering a scene works in air only (MediumIndex 1). ' ...
        'Set the medium index to 1 to render; the PSF, sweep and theory tabs handle water.']);
end
mustBeChoice(opts.Scene, pinhole.makeScene("list"), "Scene");
lim = limits();
ap = loadShape(opts.Shape, opts.ShapeFile, lim.PupilSamples(1));
mustBeChoice(opts.ImageRows, lim.ImageRows, "ImageRows");
if opts.Scene == "image-file" && opts.ImageFile == ""
    error('pinhole:api:invalidInput', ...
        'Choose an image file (ImageFile) for the "image-file" scene.');
end

% Display units -> SI
D    = opts.Diameter_um * 1e-6;
L    = opts.ImageDistance_mm * 1e-3;
dObj = opts.ObjectDistance_m;

sceneArgs = {};
if opts.Scene == "image-file"
    sceneArgs = {"ImageFile", opts.ImageFile, "Rows", opts.ImageRows};
end
[scene, sInfo] = pinhole.makeScene(opts.Scene, opts.FieldOfView_deg, sceneArgs{:});
[oi, notes]    = pinhole.renderScene(scene, D, L, dObj, Shape=opts.Shape, ...
    ShapeFile=opts.ShapeFile);

out.image       = toUint8(oiGet(oi, 'rgb'));
dx              = oiGet(oi, 'sample spacing', 'm');      % [row col] spacing
[rows, cols]    = deal(oiGet(oi, 'rows'), oiGet(oi, 'cols'));
out.imageWidth_mm = dx(2) * cols * 1e3;
out.imageX_mm   = [-1 1] * dx(2) * cols / 2 * 1e3;
out.imageY_mm   = [-1 1] * dx(1) * rows / 2 * 1e3;
out.sceneImage  = toUint8(sceneGet(scene, 'rgb'));
out.sceneWidth_m = 2 * dObj * tand(opts.FieldOfView_deg / 2);
out.description = string(sInfo.description);
out.notes       = string(notes);

out.edgeMTF50_cyc_per_mm = NaN;
out.psfMTF50_cyc_per_mm  = NaN;
if ~isnan(sInfo.edgeSlope)
    out.edgeMTF50_cyc_per_mm = pinhole.edgeMTF50(oi, sInfo.edgeSlope);
    [wvf, info] = pinhole.createWvf(D, L, dObj, 400:25:700, Aperture=ap);
    m = pinhole.psfMetrics(pinhole.broadbandPSF(wvf, 'EE'), info.dx, D, ...
        OpenArea=info.openArea);
    out.psfMTF50_cyc_per_mm = m.mtf50;
end
out.oi = oi;
out.shape = shapeDisplay(ap, opts.Diameter_um);
end

function u = toUint8(rgb)
%TOUINT8 Clip a [0,1] image and convert it to uint8.
u = uint8(round(255 * min(max(rgb, 0), 1)));
end
