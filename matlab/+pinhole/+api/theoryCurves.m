function out = theoryCurves(opts)
%THEORYCURVES Closed-form blur sizes over a log-spaced range of diameters.
%
%   out = pinhole.api.theoryCurves(Name=Value)
%
%   Part of the backend boundary the app calls: display units in and out.
%
%   Name-Value inputs (ranges in limits(), returned by pinhole.api.init)
%     DiameterMin_um, DiameterMax_um - Diameter range (um). Default 20-2000.
%     NPoints          - Number of log-spaced diameters. Default 200.
%     ImageDistance_mm, ObjectDistance_m, MediumIndex - as in pinhole.api.psfCase
%     Source, Wavelength_nm - as in pinhole.api.psfCase; broadband light
%                        uses 555 nm for the theory values
%
%   Output struct out
%     diameters_um, geometricBlur_um, airyDiameter_um, fresnelNumber - over D
%     crossover_um, rayleigh_um, oneFresnelZone_um, peakNormD_um,
%     effectiveDistance_mm - scalars
%     theoryWavelength_nm, mediumIndex
%
%   Errors: pinhole:api:outOfRange, :invalidChoice, :invalidInput.
%
%   See also pinhole.theory, pinhole.api.light.

arguments
    opts.DiameterMin_um   (1,1) double {mustBeWithin(opts.DiameterMin_um, "TheoryDiameter_um")} = 20
    opts.DiameterMax_um   (1,1) double {mustBeWithin(opts.DiameterMax_um, "TheoryDiameter_um")} = 2000
    opts.NPoints          (1,1) double {mustBeInteger, mustBeWithin(opts.NPoints, "NPoints")} = 200
    opts.ImageDistance_mm (1,1) double {mustBeWithin(opts.ImageDistance_mm, "ImageDistance_mm")} = 50
    opts.ObjectDistance_m (1,1) double {mustBeWithin(opts.ObjectDistance_m, "ObjectDistance_m")} = Inf
    opts.Source           (1,1) string {mustBeChoice(opts.Source, ["mono" "EE" "tungsten" "D65"], "Source")} = "mono"
    opts.Wavelength_nm    (1,1) double {mustBeWithin(opts.Wavelength_nm, "Wavelength_nm")} = 550
    opts.MediumIndex      (1,1) double {mustBeWithin(opts.MediumIndex, "MediumIndex")} = 1
end
if opts.DiameterMax_um <= opts.DiameterMin_um
    error('pinhole:api:invalidInput', 'DiameterMax_um must be larger than DiameterMin_um.');
end

% Display units -> SI
D = logspace(log10(opts.DiameterMin_um), log10(opts.DiameterMax_um), opts.NPoints) * 1e-6;
L = opts.ImageDistance_mm * 1e-3;

[~, thWave] = pinhole.api.light(opts.Source, opts.Wavelength_nm);
t = theoryDisplay(pinhole.theory(D, L, opts.ObjectDistance_m, thWave, ...
    MediumIndex=opts.MediumIndex), thWave);

out.diameters_um         = D * 1e6;
out.geometricBlur_um     = t.geometricBlur_um;
out.airyDiameter_um      = t.airyDiameter_um;
out.fresnelNumber        = t.fresnelNumber;
out.crossover_um         = t.crossover_um;
out.rayleigh_um          = t.rayleigh_um;
out.oneFresnelZone_um    = t.oneFresnelZone_um;
out.peakNormD_um         = t.peakNormD_um;
out.effectiveDistance_mm = t.effectiveDistance_mm;
out.theoryWavelength_nm  = thWave;
out.mediumIndex          = opts.MediumIndex;
end
