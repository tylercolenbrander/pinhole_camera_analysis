function out = sweepCase(opts)
%SWEEPCASE Sharpness metrics over a log-spaced range of pinhole diameters.
%
%   out = pinhole.api.sweepCase(Name=Value)
%
%   Part of the backend boundary the app calls: display units in and out.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     DiameterMin_um, DiameterMax_um - Diameter range (um). Default 100-600.
%                        DiameterMax_um >= 1.2 x DiameterMin_um.
%     NDiameters       - Number of log-spaced diameters. Default 15.
%     ImageDistance_mm, ObjectDistance_m, Source, Wavelength_nm, Shape,
%     ShapeFile, NPixels, PupilSamples - as in pinhole.api.psfCase
%                        (the diameters are the size D of the enclosing circle)
%
%   Output struct out
%     diameters_um     - The diameters (row vector)
%     mtf50_cyc_per_mm, mtf50x_cyc_per_mm, mtf50y_cyc_per_mm, ee50_um,
%     peakGain, axialGain - Metric at each diameter
%     best             - Best diameter (um) per metric: mtf50_um, mtf50x_um,
%                        mtf50y_um, ee50_um, peakGain_um, axialGain_um (pinhole.findBest rules);
%                        NaN when the optimum is at the edge of the range
%     crossover_um, rayleigh_um, oneFresnelZone_um, peakNormD_um - Closed
%                        forms at the theory wavelength
%     theoryWavelength_nm
%     shape            - description, image, openFraction (see shapeDisplay;
%                        no sizes, as D varies)
%
%   Errors: as pinhole.api.psfCase.
%
%   See also pinhole.sweep, pinhole.findBest, pinhole.api.psfCase.

arguments
    opts.DiameterMin_um   (1,1) double {mustBeWithin(opts.DiameterMin_um, "Diameter_um")} = 100
    opts.DiameterMax_um   (1,1) double {mustBeWithin(opts.DiameterMax_um, "Diameter_um")} = 600
    opts.NDiameters       (1,1) double {mustBeInteger, mustBeWithin(opts.NDiameters, "NDiameters")} = 15
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = 50
    opts.ObjectDistance_m (1,1) double {mustBeWithin(opts.ObjectDistance_m, "ObjectDistance_m")} = Inf
    opts.Source           (1,1) string {mustBeChoice(opts.Source, ["mono" "EE" "tungsten" "D65"], "Source")} = "mono"
    opts.Wavelength_nm    (1,1) double {mustBeWithin(opts.Wavelength_nm, "Wavelength_nm")} = 550
    opts.Shape            (1,1) string = "circle"
    opts.NPixels          (1,1) double {mustBeChoice(opts.NPixels, [256 512 1024 2048], "NPixels")} = 1024
    opts.PupilSamples     (1,1) double {mustBeWithin(opts.PupilSamples, "PupilSamples")} = 128
    opts.ShapeFile        (1,1) string {mustBeMaskFile} = ""
end
ap = loadShape(opts.Shape, opts.ShapeFile, opts.PupilSamples);
checkBroadband(opts.Source, opts.NPixels, opts.NDiameters);
lim = limits();
if opts.DiameterMax_um < lim.SweepMinRatio * opts.DiameterMin_um
    error('pinhole:api:invalidInput', ...
        'DiameterMax_um must be at least %g times DiameterMin_um.', lim.SweepMinRatio);
end

% Display units -> SI
D    = logspace(log10(opts.DiameterMin_um), log10(opts.DiameterMax_um), opts.NDiameters) * 1e-6;
L    = opts.ImageDistance_mm * 1e-3;
dObj = opts.ObjectDistance_m;

[waves, thWave] = pinhole.api.light(opts.Source, opts.Wavelength_nm);
common = {'NPixels', opts.NPixels, 'PupilSamples', opts.PupilSamples, ...
    'Shape', opts.Shape, 'ShapeFile', opts.ShapeFile, 'Verbose', false};
if opts.Source == "mono"
    res = pinhole.sweep(D, L, dObj, 'Waves', waves, 'MonoWaves', waves, ...
        'Sources', {}, common{:});
    vals = res.mono;  best = res.best.mono;
else
    res = pinhole.sweep(D, L, dObj, 'Waves', waves, 'MonoWaves', 550, ...
        'Sources', {char(opts.Source)}, common{:});
    vals = res.broad; best = res.best.broad;
end

% --- SI -> display units --------------------------------------------------
out.diameters_um     = res.D * 1e6;
out.mtf50_cyc_per_mm  = reshape(vals.mtf50, 1, []);
out.mtf50x_cyc_per_mm = reshape(vals.mtf50x, 1, []);
out.mtf50y_cyc_per_mm = reshape(vals.mtf50y, 1, []);
out.ee50_um          = reshape(vals.ee50, 1, []) * 1e6;
out.peakGain         = reshape(vals.peakGain, 1, []);
out.axialGain        = reshape(vals.axialGain, 1, []);
out.best.mtf50_um     = best.mtf50 * 1e6;
out.best.mtf50x_um    = best.mtf50x * 1e6;
out.best.mtf50y_um    = best.mtf50y * 1e6;
out.best.ee50_um      = best.ee50 * 1e6;
out.best.peakGain_um  = best.peakGain * 1e6;
out.best.axialGain_um = best.axialGain * 1e6;

t = theoryDisplay(pinhole.theory(1, L, dObj, thWave), thWave);  % D-independent values
out.crossover_um        = t.crossover_um;
out.rayleigh_um         = t.rayleigh_um;
out.oneFresnelZone_um   = t.oneFresnelZone_um;
out.peakNormD_um        = t.peakNormD_um;
out.theoryWavelength_nm = thWave;
shape = shapeDisplay(ap, NaN);
out.shape = struct('description', shape.description, 'image', shape.image, ...
    'openFraction', shape.openFraction);
end
