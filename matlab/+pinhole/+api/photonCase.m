function out = photonCase(opts)
%PHOTONCASE Finest detectable grating and best pinhole when photon noise limits vision.
%
%   out = pinhole.api.photonCase(Name=Value)
%
%   Part of the backend boundary the app calls: display units in and out.
%   Computes the MTF of each pinhole diameter at one wavelength, then for
%   each light level finds the finest grating a receptor behind the
%   pinhole can detect above photon noise (pinhole.photonLimit) and the
%   diameter that makes it finest.  The MTFs do not depend on the light,
%   so many light levels cost one set of MTFs.  The defaults are the eye
%   of Nautilus (pinhole.nautilus); some of them are provisional.
%
%   The MTFs come from pinhole.pupilMTF, not from the wavefront grid that
%   pinhole.api.psfCase and sweepCase use: a pinhole of a few mm a few mm
%   from the image (Nautilus) is far too large for that grid.  The two
%   agree where both work (test_pinhole).  The MTF is averaged over the
%   grating's direction, as psfCase's is.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     DiameterMin_um, DiameterMax_um - Diameter range (um). Default 40-4000.
%                        DiameterMax_um >= 1.2 x DiameterMin_um.
%     NDiameters       - Number of log-spaced diameters. Default 21.
%     RadianceMin_lit, RadianceMax_lit - Light range, in lit (log10
%                        photons m^-2 s^-1 sr^-1 nm^-1; Nilsson & Smolka
%                        2021): starlit scenes about 9, sunlit about 18.
%                        Default 8-19.
%     NRadiances       - Number of evenly spaced light levels. Default 12.
%     ImageDistance_mm - Pinhole-to-image distance L (mm). Default 8.7.
%     ObjectDistance_m - Object distance (m); Inf (default) at infinity.
%     Wavelength_nm    - The one wavelength computed (nm). Default 465.
%     MediumIndex      - Refractive index of the medium. Default 1.34.
%     Shape, ShapeFile - as in pinhole.api.psfCase
%     PupilSamples     - Samples across the pinhole's shape for the MTF
%                        (pinhole.pupilMTF). Default 256.
%     Bandwidth_nm     - Band the receptor absorbs; lit x Bandwidth_nm is
%                        the photon radiance used. Default: the Nautilus
%                        pigment, pinhole.pigmentBandwidth(465).
%     ReceptorDiameter_um - Receptor diameter d (um). Default: the Nautilus
%                        value from receptor density, about 8.
%     IntegrationTime_ms  - Integration time (ms). Default 50.
%     Efficiency       - Fraction of the photons reaching a receptor that
%                        it uses (0-1]. Default 0.42.
%     Contrast         - Grating contrast C (0-1]. Default 1.
%     Threshold        - Noise standard deviations k needed. Default 1.
%                        Only k/C matters; it acts as a change of light.
%     DepthRanges_m    - Depth ranges to mark (m), one [top bottom] per
%                        row. Default the Nautilus daytime depths.
%     SurfaceRadiance_lit - Radiance just below the surface (lit). Default 17.5.
%     Attenuation_per_m   - Diffuse attenuation Kd of the water (1/m).
%                        Default 0.025.
%
%   Output struct out
%     diameters_um         - The diameters (row)
%     radiances_lit        - The light levels (row)
%     cutoff_cyc_per_deg   - Finest detectable grating, (iRadiance, iDiameter),
%                            cycles per degree of visual angle; 0 when
%                            nothing is detectable
%     minSeparableAngle_deg - Width of one stripe at that grating,
%                            1/(2 x cutoff) (Inf when nothing is detectable)
%     photonsPerReceptor   - Mean photons per receptor per integration
%                            time, (iRadiance, iDiameter)
%     best                 - Per light level (rows): diameter_um (NaN when the
%                            optimum is at the edge of the diameter range or
%                            nothing is detectable), cutoff_cyc_per_deg,
%                            minSeparableAngle_deg
%     depthRanges_m        - The depth ranges (rows)
%     depthRanges_lit      - The daylight radiance at those depths (lit)
%     contrast, threshold, mediumIndex, wavelength_nm - As used
%     shape                - description, image, openFraction
%
%   Errors: as pinhole.api.sweepCase, plus pinhole:api:invalidInput for an
%   empty light range or a depth range whose top is below its bottom.
%
%   See also pinhole.photonLimit, pinhole.depthRadiance, pinhole.nautilus,
%   pinhole.api.sweepCase.

arguments
    opts.DiameterMin_um   (1,1) double {mustBeWithin(opts.DiameterMin_um, "Diameter_um")} = 40
    opts.DiameterMax_um   (1,1) double {mustBeWithin(opts.DiameterMax_um, "Diameter_um")} = 4000
    opts.NDiameters       (1,1) double {mustBeInteger, mustBeWithin(opts.NDiameters, "NDiameters")} = 21
    opts.RadianceMin_lit  (1,1) double {mustBeWithin(opts.RadianceMin_lit, "Radiance_lit")} = 8
    opts.RadianceMax_lit  (1,1) double {mustBeWithin(opts.RadianceMax_lit, "Radiance_lit")} = 19
    opts.NRadiances       (1,1) double {mustBeInteger, mustBeWithin(opts.NRadiances, "NRadiances")} = 12
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = nautilusDisplay("ImageDistance_mm")
    opts.ObjectDistance_m (1,1) double {mustBeWithin(opts.ObjectDistance_m, "ObjectDistance_m")} = Inf
    opts.Wavelength_nm    (1,1) double {mustBeWithin(opts.Wavelength_nm, "Wavelength_nm")} = nautilusDisplay("Wavelength_nm")
    opts.MediumIndex      (1,1) double {mustBeWithin(opts.MediumIndex, "MediumIndex")} = nautilusDisplay("MediumIndex")
    opts.Shape            (1,1) string = "circle"
    opts.ShapeFile        (1,1) string {mustBeMaskFile} = ""
    opts.PupilSamples     (1,1) double {mustBeInteger, mustBeWithin(opts.PupilSamples, "PupilSamples")} = 256
    opts.Bandwidth_nm     (1,1) double {mustBeWithin(opts.Bandwidth_nm, "Bandwidth_nm")} = nautilusDisplay("Bandwidth_nm")
    opts.ReceptorDiameter_um (1,1) double {mustBeWithin(opts.ReceptorDiameter_um, "ReceptorDiameter_um")} = nautilusDisplay("ReceptorDiameter_um")
    opts.IntegrationTime_ms  (1,1) double {mustBeWithin(opts.IntegrationTime_ms, "IntegrationTime_ms")} = nautilusDisplay("IntegrationTime_ms")
    opts.Efficiency       (1,1) double {mustBeWithin(opts.Efficiency, "Efficiency")} = nautilusDisplay("Efficiency")
    opts.Contrast         (1,1) double {mustBeWithin(opts.Contrast, "Contrast")} = 1
    opts.Threshold        (1,1) double {mustBeWithin(opts.Threshold, "Threshold")} = 1
    opts.DepthRanges_m    (:,2) double = nautilusDisplay("DepthRanges_m")
    opts.SurfaceRadiance_lit (1,1) double {mustBeWithin(opts.SurfaceRadiance_lit, "Radiance_lit")} = nautilusDisplay("SurfaceRadiance_lit")
    opts.Attenuation_per_m   (1,1) double {mustBeWithin(opts.Attenuation_per_m, "Attenuation_per_m")} = nautilusDisplay("Attenuation_per_m")
end
lim = limits();
ap = loadShape(opts.Shape, opts.ShapeFile, opts.PupilSamples);
if opts.DiameterMax_um < lim.SweepMinRatio * opts.DiameterMin_um
    error('pinhole:api:invalidInput', ...
        'DiameterMax_um must be at least %g times DiameterMin_um.', lim.SweepMinRatio);
end
if opts.RadianceMax_lit <= opts.RadianceMin_lit
    error('pinhole:api:invalidInput', 'RadianceMax_lit must be larger than RadianceMin_lit.');
end
arrayfun(@(z) mustBeWithin(z, "Depth_m"), opts.DepthRanges_m);
if any(opts.DepthRanges_m(:, 2) <= opts.DepthRanges_m(:, 1))
    error('pinhole:api:invalidInput', ...
        'Each row of DepthRanges_m must be [top bottom] with the bottom deeper (larger).');
end

% Display units -> SI
D        = logspace(log10(opts.DiameterMin_um), log10(opts.DiameterMax_um), opts.NDiameters) * 1e-6;
L        = opts.ImageDistance_mm * 1e-3;
lit      = linspace(opts.RadianceMin_lit, opts.RadianceMax_lit, opts.NRadiances);
radiance = 10.^lit * opts.Bandwidth_nm;      % photons m^-2 s^-1 sr^-1 in the band
receptor = {'ReceptorDiameter', opts.ReceptorDiameter_um * 1e-6, ...
    'IntegrationTime', opts.IntegrationTime_ms * 1e-3, 'Efficiency', opts.Efficiency, ...
    'Contrast', opts.Contrast, 'Threshold', opts.Threshold};

nAngles = 12;
if ap.name == "circle"
    nAngles = 1;                                % the same in every direction
end

nR = numel(lit); nD = numel(D);
cutoff = zeros(nR, nD); photons = zeros(nR, nD);
for iD = 1:nD
    m = pinhole.pupilMTF(ap.mask, D(iD), L, opts.ObjectDistance_m, opts.Wavelength_nm, ...
        MediumIndex=opts.MediumIndex, Samples=opts.PupilSamples, NAngles=nAngles, ...
        NFrequencies=128);
    p = pinhole.photonLimit(m.freq.', m.mtf.', ap.openFraction * D(iD)^2, L, ...
        radiance, receptor{:});
    cutoff(:, iD)  = p.cutoffPerDegree;
    photons(:, iD) = p.photons;
end
bestD = nan(nR, 1); bestCutoff = max(cutoff, [], 2);
for iR = 1:nR
    if bestCutoff(iR) > 0
        [bestD(iR), v] = pinhole.bestDiameter(D, cutoff(iR, :), "max");
        if isfinite(v), bestCutoff(iR) = v; end
    end
end

% --- SI -> display units --------------------------------------------------
out.diameters_um          = D * 1e6;
out.radiances_lit         = lit;
out.cutoff_cyc_per_deg    = cutoff;
out.minSeparableAngle_deg = 1 ./ (2 * cutoff);
out.photonsPerReceptor    = photons;
out.best.diameter_um          = bestD.' * 1e6;
out.best.cutoff_cyc_per_deg   = bestCutoff.';
out.best.minSeparableAngle_deg = 1 ./ (2 * bestCutoff.');
out.depthRanges_m   = opts.DepthRanges_m;
out.depthRanges_lit = pinhole.depthRadiance(opts.DepthRanges_m, ...
    opts.SurfaceRadiance_lit, opts.Attenuation_per_m);
out.contrast      = opts.Contrast;
out.threshold     = opts.Threshold;
out.mediumIndex   = opts.MediumIndex;
out.wavelength_nm = opts.Wavelength_nm;
shape = shapeDisplay(ap, NaN);
out.shape = struct('description', shape.description, 'image', shape.image, ...
    'openFraction', shape.openFraction);
end
