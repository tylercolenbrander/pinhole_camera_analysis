function out = theoryCurves(p)
%THEORYCURVES Closed-form blur sizes over a range of pinhole diameters.
%
%   out = pinhole.api.theoryCurves(p)
%
%   Input struct p (SI units)
%     D      - Pinhole diameters (m), row vector
%     L      - Pinhole-to-image distance (m)
%     dObj   - Object distance (m); Inf allowed
%     source - "mono" or a broadband spectrum (pinhole.api.light)
%     waveNM - Wavelength (nm) for "mono"; broadband light uses 555 nm
%
%   Output struct out: pinhole.theory(p.D, p.L, p.dObj, theoryWaveNM) plus
%     D, theoryWaveNM
%     geomBlur, airyDiam, fresnelNum - row vectors over D
%     crossoverD, rayleighD, peakGainD, peakNormD, Leff - scalars (m)
%
%   See also pinhole.theory, pinhole.api.light.

arguments
    p (1,1) struct
end

[~, thWave] = pinhole.api.light(p.source, p.waveNM);
out   = pinhole.theory(p.D, p.L, p.dObj, thWave);
out.D = p.D;
out.theoryWaveNM = thWave;
end
