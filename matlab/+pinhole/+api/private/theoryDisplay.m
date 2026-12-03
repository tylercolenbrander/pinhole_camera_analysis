function d = theoryDisplay(t, waveNM)
%THEORYDISPLAY Convert a pinhole.theory struct (SI) to display units.
%
%   d = theoryDisplay(t, waveNM)
%
%   Inputs
%     t      - Output of pinhole.theory (lengths in m)
%     waveNM - The wavelength t was computed at (nm)
%
%   Output struct d (scalars or arrays, as in t)
%     wavelength_nm, geometricBlur_um, airyDiameter_um, crossover_um,
%     rayleigh_um, oneFresnelZone_um (peakGainD), peakNormD_um,
%     effectiveDistance_mm, fresnelNumber
%
%   See also pinhole.theory.

d.wavelength_nm        = waveNM;
d.geometricBlur_um     = t.geomBlur   * 1e6;
d.airyDiameter_um      = t.airyDiam   * 1e6;
d.crossover_um         = t.crossoverD * 1e6;
d.rayleigh_um          = t.rayleighD  * 1e6;
d.oneFresnelZone_um    = t.peakGainD  * 1e6;
d.peakNormD_um         = t.peakNormD  * 1e6;
d.effectiveDistance_mm = t.Leff       * 1e3;
d.fresnelNumber        = t.fresnelNum;
end
