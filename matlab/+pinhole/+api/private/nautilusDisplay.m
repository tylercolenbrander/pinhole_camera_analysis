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
%     Provisional - Names of the fields with no Nautilus measurement behind
%                   them (Efficiency is half measured: its transduction
%                   part is provisional)
%
%   See also pinhole.nautilus, pinhole.api.init, pinhole.api.photonCase.

arguments
    name (1,1) string = ""
end
p = pinhole.nautilus();
s.ImageDistance_mm    = p.imageDistance * 1e3;
s.PupilRange_um       = p.pupilRange * 1e6;
s.MediumIndex         = p.mediumIndex;
s.Wavelength_nm       = p.wavelength;
s.ReceptorDiameter_um = p.receptorDiameter * 1e6;
s.IntegrationTime_ms  = p.integrationTime * 1e3;
s.Efficiency          = p.efficiency;
s.Bandwidth_nm        = p.bandwidth;
s.SurfaceRadiance_lit = p.surfaceLit;
s.Attenuation_per_m   = p.attenuation;
s.DepthRanges_m       = p.daytimeDepths;
s.MeasuredAcuity_deg  = p.measuredAcuity;
s.Provisional = ["Efficiency" "ReceptorDiameter_um" "IntegrationTime_ms" "Bandwidth_nm" ...
    "SurfaceRadiance_lit" "Attenuation_per_m"];
if name == ""
    v = s;
else
    v = s.(name);
end
end
