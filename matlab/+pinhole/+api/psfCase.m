function out = psfCase(opts)
%PSFCASE One pinhole configuration: PSF, MTF, sharpness metrics and theory.
%
%   out = pinhole.api.psfCase(Name=Value)
%
%   Part of the backend boundary the app calls: inputs and outputs are in
%   display units, named with their unit.  Converts to SI, calls the
%   +pinhole package, and returns plot-ready values.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     Diameter_um      - Pinhole size D (um): the diameter of the circle
%                        enclosing the shape. Default 229.
%     ImageDistance_mm - Pinhole-to-image distance L (mm). Default 50.
%     ObjectDistance_m - Object distance (m); Inf (default) means at infinity.
%     Source           - "mono" (default), "EE", "tungsten" or "D65"
%     Wavelength_nm    - Wavelength (nm) for "mono". Default 550.
%     Shape            - Pinhole shape, one of pinhole.aperture("list").
%                        Default "circle".
%     ShapeFile        - Black-and-white image for Shape "mask-file" (PNG,
%                        BMP or TIFF; see pinhole.aperture for the rules)
%     NPixels          - Grid samples per side: 256, 512, 1024 (default), 2048
%     PupilSamples     - Minimum samples across the pinhole. Default 128.
%     MediumIndex      - Refractive index of the medium filling the whole
%                        light path (1, air, default; seawater 1.34).
%                        Wavelengths stay vacuum values; the optics use
%                        lambda/n.
%
%   Output struct out
%     metrics  - mtf50_cyc_per_mm (orientation-averaged), mtf50x_cyc_per_mm
%                and mtf50y_cyc_per_mm (along the x and y frequency axes),
%                ee50_um, peakGain, axialGain (dimensionless; relative to
%                the light through the open area), peakNorm_per_mm2
%     theory   - Closed-form values at the theory wavelength:
%                wavelength_nm, geometricBlur_um, airyDiameter_um,
%                crossover_um, rayleigh_um, oneFresnelZone_um, peakNormD_um,
%                effectiveDistance_mm, fresnelNumber
%     psf      - image (normalized to peak 1) and x_um (same axis for rows
%                and columns).  Box-averaged to at most about 201 samples
%                per side, cropped to +/-1.5x the larger of the geometric
%                blur and the Airy diameter.
%     mtf      - freq_cyc_per_mm, values (radially averaged), valuesX and
%                valuesY (along the x and y axes), up to 1.2x the
%                diffraction cutoff D/(lambda_min*L)
%     shape    - The shape, ready to plot: description, image, x_um,
%                openFraction, openArea_um2, equalAreaDiameter_um,
%                minOpening_um (see shapeDisplay)
%     sampling - dx_um, pupilSamples, nPixels, defocus_diopters
%     wavelengths_nm - The wavelengths computed (vacuum values)
%     mediumIndex    - The MediumIndex used
%
%   Errors: pinhole:api:outOfRange, :invalidChoice, :invalidInput,
%   :fileNotFound, :unsupportedFile, :unreadableImage, :shapeSampling, and
%   pinhole:aperture:* for a shape file that breaks the rules.
%
%   See also pinhole.createWvf, pinhole.psfMetrics, pinhole.theory.

arguments
    opts.Diameter_um      (1,1) double {mustBeWithin(opts.Diameter_um, "Diameter_um")} = 229
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = 50
    opts.ObjectDistance_m (1,1) double {mustBeWithin(opts.ObjectDistance_m, "ObjectDistance_m")} = Inf
    opts.Source           (1,1) string {mustBeChoice(opts.Source, ["mono" "EE" "tungsten" "D65"], "Source")} = "mono"
    opts.Wavelength_nm    (1,1) double {mustBeWithin(opts.Wavelength_nm, "Wavelength_nm")} = 550
    opts.Shape            (1,1) string = "circle"
    opts.NPixels          (1,1) double {mustBeChoice(opts.NPixels, [256 512 1024 2048], "NPixels")} = 1024
    opts.PupilSamples     (1,1) double {mustBeWithin(opts.PupilSamples, "PupilSamples")} = 128
    opts.ShapeFile        (1,1) string {mustBeMaskFile} = ""
    opts.MediumIndex      (1,1) double {mustBeWithin(opts.MediumIndex, "MediumIndex")} = 1
end
n = opts.MediumIndex;
ap = loadShape(opts.Shape, opts.ShapeFile, opts.PupilSamples);
checkBroadband(opts.Source, opts.NPixels);

% Display units -> SI
D    = opts.Diameter_um * 1e-6;
L    = opts.ImageDistance_mm * 1e-3;
dObj = opts.ObjectDistance_m;

[waves, thWave] = pinhole.api.light(opts.Source, opts.Wavelength_nm);
[wvf, info] = pinhole.createWvf(D, L, dObj, waves, ...
    NPixels=opts.NPixels, PupilSamples=opts.PupilSamples, Aperture=ap, MediumIndex=n);

if opts.Source == "mono"
    psf = wvfGet(wvf, 'psf', opts.Wavelength_nm);
else
    psf = pinhole.broadbandPSF(wvf, char(opts.Source));
end
psf = max(psf, 0);
m = pinhole.psfMetrics(psf, info.dx, D, OpenArea=info.openArea);

% --- Metrics and theory, in display units ---------------------------------
out.metrics.mtf50_cyc_per_mm  = m.mtf50;
out.metrics.mtf50x_cyc_per_mm = m.mtf50x;
out.metrics.mtf50y_cyc_per_mm = m.mtf50y;
out.metrics.ee50_um          = m.ee50 * 1e6;
out.metrics.peakGain         = m.peakGain;
out.metrics.axialGain        = m.axialGain;
out.metrics.peakNorm_per_mm2 = m.peakNorm * 1e-6;
out.theory = theoryDisplay(pinhole.theory(D, L, dObj, thWave, MediumIndex=n), thWave);

% --- PSF display image ----------------------------------------------------
tMax = pinhole.theory(D, L, dObj, max(waves), MediumIndex=n);
nGrid = size(psf, 1);
c    = floor(nGrid/2) + 1;
half = 1.5 * max(tMax.geomBlur, tMax.airyDiam / ap.minWidthFraction);   % narrowest opening
h    = min([ceil(half / info.dx), c - 1, nGrid - c]);  % half-width in samples
f    = max(1, ceil((2*h + 1) / 201));              % box-average factor
if f > 1
    psf = conv2(psf, ones(f) / f^2, 'same');
end
k = (-floor(h/f):floor(h/f)) * f;
img = psf(c + k, c + k);
out.psf.image = img / max(img(:));
out.psf.x_um  = k * info.dx * 1e6;

% --- MTF ------------------------------------------------------------------
cutoff = D / (min(waves)*1e-9 / n * L) * 1e-3;     % cyc/mm, wavelength in the medium
keep   = m.freq <= 1.2 * cutoff;
out.mtf.freq_cyc_per_mm = reshape(m.freq(keep), 1, []);
out.mtf.values          = reshape(m.mtf(keep), 1, []);
out.mtf.valuesX         = reshape(m.mtfX(keep), 1, []);
out.mtf.valuesY         = reshape(m.mtfY(keep), 1, []);
out.shape = shapeDisplay(ap, opts.Diameter_um);

out.sampling.dx_um            = info.dx * 1e6;
out.sampling.pupilSamples     = info.pupilSamples;
out.sampling.nPixels          = opts.NPixels;
out.sampling.defocus_diopters = info.defocusDiopters;
out.wavelengths_nm = waves;
out.mediumIndex    = n;
end
