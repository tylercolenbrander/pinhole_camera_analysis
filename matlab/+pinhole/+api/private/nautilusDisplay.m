function v = nautilusDisplay(name)
%NAUTILUSDISPLAY The Nautilus values of pinhole.nautilus, in display units.
%
%   s = nautilusDisplay()        all values, a struct
%   v = nautilusDisplay(name)    one field, e.g. "ImageDistance_mm"
%
%   Used by pinhole.api.init (the app's "Nautilus" values) and as the
%   defaults of pinhole.api.photonCase, so both follow pinhole.nautilus.
%
%   Fields (names as the pinhole.api inputs take them)
%     ImageDistance_mm, PupilRange_um, MediumIndex, Wavelength_nm,
%     ReceptorDiameter_um, IntegrationTime_ms, Efficiency, Bandwidth_nm,
%     SurfaceRadiance_lit, Attenuation_per_m, DepthRanges_m,
%     MeasuredAcuity_deg
%     Basis     - Struct, the same field names: where each value came from
%                 (pinhole.nautilus's basis lines; Efficiency also lists the
%                 values it is calculated from)
%     Estimated - Names of the fields that are, or rest on, an estimate
%
%   See also pinhole.nautilus, pinhole.api.init, pinhole.api.photonCase.

arguments
    name (1,1) string = ""
end
p = pinhole.nautilus();
% Display name, value, and the pinhole.nautilus fields it comes from.
map = {
    "ImageDistance_mm",    p.imageDistance * 1e3,    "imageDistance"
    "PupilRange_um",       p.pupilRange * 1e6,       "pupilRange"
    "MediumIndex",         p.mediumIndex,            "mediumIndex"
    "Wavelength_nm",       p.wavelength,             "wavelength"
    "ReceptorDiameter_um", p.receptorDiameter * 1e6, ["receptorDiameter" "receptorDensity"]
    "IntegrationTime_ms",  p.integrationTime * 1e3,  "integrationTime"
    "Efficiency",          p.efficiency,             ["efficiency" "rhabdomLength" "absorptionCoefficient" "transduction"]
    "Bandwidth_nm",        p.bandwidth,              "bandwidth"
    "SurfaceRadiance_lit", p.surfaceLit,             "surfaceLit"
    "Attenuation_per_m",   p.attenuation,            "attenuation"
    "DepthRanges_m",       p.daytimeDepths,          "daytimeDepths"
    "MeasuredAcuity_deg",  p.measuredAcuity,         "measuredAcuity"
    };
s = struct();
basis = struct();
estimated = strings(1, 0);
for k = 1:size(map, 1)
    field = map{k, 1};
    from = map{k, 3};
    s.(field) = map{k, 2};
    lines = strings(1, numel(from));
    for j = 1:numel(from)
        lines(j) = p.basis.(from(j));
    end
    if numel(from) > 1
        lines(2:end) = from(2:end) + " - " + lines(2:end);
    end
    basis.(field) = strjoin(lines, "; ");
    if any(ismember(from, p.estimated))
        estimated(end+1) = field; %#ok<AGROW> 12 fields
    end
end
s.Basis = basis;
s.Estimated = estimated;
if name == ""
    v = s;
else
    v = s.(name);
end
end
