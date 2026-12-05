function out = bestVsDistanceCase(opts)
%BESTVSDISTANCECASE The best pinhole diameter at each of a range of object distances.
%
%   out = pinhole.api.bestVsDistanceCase(Name=Value)
%
%   Part of the backend boundary the app calls: display units in and out.
%   For each object distance, sweeps the pinhole diameter (as
%   pinhole.api.sweepCase does) and finds the best diameter, with every
%   other input held fixed.  Run it once per shape to compare shapes.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     ObjectDistanceMin_m, ObjectDistanceMax_m - Finite object distance
%                        range (m). Default 0.1-10. Max >= 1.2 x Min.
%     NDistances       - Number of log-spaced distances. Default 5.
%     IncludeInfinity  - Also compute an object at infinity (true/false).
%                        Default true.
%     DiameterMin_um, DiameterMax_um - Diameter range (um), the same at
%                        every distance. Default 50-600.
%     NDiameters       - Number of log-spaced diameters. Default 15.
%     ImageDistance_mm, Source, Wavelength_nm, Shape, ShapeFile, NPixels,
%     PupilSamples, MediumIndex - as in pinhole.api.psfCase
%   Distances x diameters is limited to limits().DistanceMaxPsfs
%   (BroadbandMaxDistancePsfs for broadband light).
%
%   Output struct out (one entry per distance, nearest first, infinity last)
%     objectDistances_m - The object distances (row vector; Inf at infinity)
%     vergence_per_m    - 1 / distance (1/m); 0 at infinity, so every
%                         distance can sit on one linear axis
%     diameters_um      - The diameters swept at every distance (row)
%     mtf50_cyc_per_mm, mtf50x_cyc_per_mm, mtf50y_cyc_per_mm, ee50_um,
%     peakGain, axialGain - Metric(iDistance, iDiameter)
%     best              - Best diameter (um) per metric at each distance:
%                         mtf50_um, mtf50x_um, mtf50y_um, ee50_um,
%                         peakGain_um, axialGain_um (pinhole.findBest
%                         rules); NaN when the optimum is at the edge of
%                         the diameter range
%     bestAtEdge        - true where best.mtf50_um is NaN (row, logical)
%     message           - Advice when bestAtEdge is true anywhere, else ""
%     crossover_um, oneFresnelZone_um - Closed forms for a circle at each
%                         distance, at the theory wavelength (row)
%     rayleigh_um       - Rayleigh's rule (does not depend on distance)
%     theoryWavelength_nm, mediumIndex
%     shape             - description, image, openFraction (see
%                         pinhole.api.sweepCase)
%
%   Errors: as pinhole.api.sweepCase, plus pinhole:api:invalidInput for a
%   distance range narrower than 1.2x or too many PSFs, and
%   pinhole:api:outOfRange for an infinite distance limit.
%
%   See also pinhole.api.sweepCase, pinhole.sweep, pinhole.findBest.

arguments
    opts.ObjectDistanceMin_m (1,1) double {mustBeWithin(opts.ObjectDistanceMin_m, "ObjectDistance_m")} = 0.1
    opts.ObjectDistanceMax_m (1,1) double {mustBeWithin(opts.ObjectDistanceMax_m, "ObjectDistance_m")} = 10
    opts.NDistances       (1,1) double {mustBeInteger, mustBeWithin(opts.NDistances, "NDistances")} = 5
    opts.IncludeInfinity  (1,1) logical = true
    opts.DiameterMin_um   (1,1) double {mustBeWithin(opts.DiameterMin_um, "Diameter_um")} = 50
    opts.DiameterMax_um   (1,1) double {mustBeWithin(opts.DiameterMax_um, "Diameter_um")} = 600
    opts.NDiameters       (1,1) double {mustBeInteger, mustBeWithin(opts.NDiameters, "NDiameters")} = 15
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = 50
    opts.Source           (1,1) string {mustBeChoice(opts.Source, ["mono" "EE" "tungsten" "D65"], "Source")} = "mono"
    opts.Wavelength_nm    (1,1) double {mustBeWithin(opts.Wavelength_nm, "Wavelength_nm")} = 550
    opts.Shape            (1,1) string = "circle"
    opts.NPixels          (1,1) double {mustBeChoice(opts.NPixels, [256 512 1024 2048], "NPixels")} = 1024
    opts.PupilSamples     (1,1) double {mustBeWithin(opts.PupilSamples, "PupilSamples")} = 128
    opts.ShapeFile        (1,1) string {mustBeMaskFile} = ""
    opts.MediumIndex      (1,1) double {mustBeWithin(opts.MediumIndex, "MediumIndex")} = 1
end
lim = limits();
if ~isfinite(opts.ObjectDistanceMin_m) || ~isfinite(opts.ObjectDistanceMax_m)
    error('pinhole:api:outOfRange', ['ObjectDistanceMin_m and ObjectDistanceMax_m must be ' ...
        'finite; use IncludeInfinity=true to add an object at infinity.']);
end
ap = loadShape(opts.Shape, opts.ShapeFile, opts.PupilSamples);
checkBroadband(opts.Source, opts.NPixels, opts.NDiameters);
if opts.ObjectDistanceMax_m < lim.SweepMinRatio * opts.ObjectDistanceMin_m
    error('pinhole:api:invalidInput', ...
        'ObjectDistanceMax_m must be at least %g times ObjectDistanceMin_m.', lim.SweepMinRatio);
end
if opts.DiameterMax_um < lim.SweepMinRatio * opts.DiameterMin_um
    error('pinhole:api:invalidInput', ...
        'DiameterMax_um must be at least %g times DiameterMin_um.', lim.SweepMinRatio);
end
nPsfs = (opts.NDistances + opts.IncludeInfinity) * opts.NDiameters;
maxPsfs = lim.DistanceMaxPsfs;
if opts.Source ~= "mono"
    maxPsfs = lim.BroadbandMaxDistancePsfs;
end
if nPsfs > maxPsfs
    error('pinhole:api:invalidInput', ['This sweep needs %d PSFs (distances x diameters); ' ...
        'at most %d are allowed for %s light. Use fewer distances or diameters.'], ...
        nPsfs, maxPsfs, opts.Source);
end

% Display units -> SI
D    = logspace(log10(opts.DiameterMin_um), log10(opts.DiameterMax_um), opts.NDiameters) * 1e-6;
L    = opts.ImageDistance_mm * 1e-3;
dObj = logspace(log10(opts.ObjectDistanceMin_m), log10(opts.ObjectDistanceMax_m), opts.NDistances);
dObj([1 end]) = [opts.ObjectDistanceMin_m opts.ObjectDistanceMax_m];   % exact ends
if opts.IncludeInfinity
    dObj(end+1) = Inf;
end

[vals, best, res, thWave] = sweepMetrics(D, L, dObj, opts);

% --- SI -> display units --------------------------------------------------
out.objectDistances_m = dObj;
out.vergence_per_m    = 1 ./ dObj;
out.diameters_um      = res.D * 1e6;
out.mtf50_cyc_per_mm  = vals.mtf50.';                 % (iD, iObj) -> (iObj, iD)
out.mtf50x_cyc_per_mm = vals.mtf50x.';
out.mtf50y_cyc_per_mm = vals.mtf50y.';
out.ee50_um           = vals.ee50.' * 1e6;
out.peakGain          = vals.peakGain.';
out.axialGain         = vals.axialGain.';
out.best.mtf50_um     = reshape(best.mtf50, 1, []) * 1e6;
out.best.mtf50x_um    = reshape(best.mtf50x, 1, []) * 1e6;
out.best.mtf50y_um    = reshape(best.mtf50y, 1, []) * 1e6;
out.best.ee50_um      = reshape(best.ee50, 1, []) * 1e6;
out.best.peakGain_um  = reshape(best.peakGain, 1, []) * 1e6;
out.best.axialGain_um = reshape(best.axialGain, 1, []) * 1e6;
out.bestAtEdge        = isnan(out.best.mtf50_um);
out.message           = edgeMessage(out.bestAtEdge, dObj);

t = theoryDisplay(pinhole.theory(1, L, dObj, thWave, MediumIndex=opts.MediumIndex), thWave);
out.crossover_um        = t.crossover_um;
out.oneFresnelZone_um   = t.oneFresnelZone_um;
out.rayleigh_um         = t.rayleigh_um;
out.theoryWavelength_nm = thWave;
out.mediumIndex         = opts.MediumIndex;
shape = shapeDisplay(ap, NaN);
out.shape = struct('description', shape.description, 'image', shape.image, ...
    'openFraction', shape.openFraction);
end

function msg = edgeMessage(atEdge, dObj)
%EDGEMESSAGE Advice for distances whose best diameter is outside the range.
msg = "";
if any(atEdge)
    msg = sprintf(['The best diameter (MTF50) is at the edge of the diameter range at ' ...
        '%s m; widen the diameter range to find it there.'], ...
        strjoin(compose("%g", dObj(atEdge)), ", "));
end
end
