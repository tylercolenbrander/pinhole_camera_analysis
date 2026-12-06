function [lit, info] = lampLit(luminance, lamp, lambdaMax)
%LAMPLIT Radiance of a lamp-lit surface, in lit, as a pigment sees it.
%
%   lit = pinhole.lampLit(luminance, lamp, lambdaMax)
%   [lit, info] = pinhole.lampLit(...)
%
%   Turns a luminance (cd/m^2), measured under a lamp of known spectrum,
%   into the photon radiance a visual pigment absorbs.  The lamp's
%   spectral power (from ISETCam's data/lights) is scaled to the
%   luminance, converted to photons, and averaged over the pigment's
%   absorbance (pinhole.pigmentAbsorbance):
%
%       q_eff = int q(lambda) s(lambda) dlambda / int s(lambda) dlambda,
%       lit   = log10(q_eff).
%
%   With pinhole.pigmentBandwidth as the bandwidth this gives the photon
%   catch of pinhole.photonLimit, also for a lamp with spectral lines.
%   Only the lamp's wavelengths count (they cover the visible band).
%
%   Inputs
%     luminance - Luminance of the surface (cd/m^2)
%     lamp      - Name of a file in ISETCam's data/lights, e.g.
%                 "Fluorescent2" (CIE F2, cool white fluorescent)
%     lambdaMax - Peak wavelength of the pigment (nm)
%
%   Outputs
%     lit  - Effective radiance (lit: log10 photons m^-2 s^-1 sr^-1 nm^-1)
%     info - Struct: wave_nm, energy (W m^-2 sr^-1 nm^-1), photons
%            (photons m^-2 s^-1 sr^-1 nm^-1), both at each wavelength,
%            and comment (the lamp file's description)
%
%   See also pinhole.pigmentAbsorbance, pinhole.pigmentBandwidth,
%   ieReadSpectra, ieLuminanceFromEnergy, Energy2Quanta.

arguments
    luminance (1,1) double {mustBePositive}
    lamp      (1,1) string {mustBeNonzeroLengthText}
    lambdaMax (1,1) double {mustBeBetween(lambdaMax, 350, 700)}
end
file = fullfile(isetRootPath, 'data', 'lights', lamp + ".mat");
if ~isfile(file)
    error('pinhole:lampLit:lamp', ...
        'No lamp "%s" in %s. Give the name of a .mat file there, e.g. "Fluorescent2".', ...
        lamp, fullfile(isetRootPath, 'data', 'lights'));
end
[spd, wave, comment] = ieReadSpectra(file);
wave = wave(:);
spd = spd(:, 1);                                   % any scale: set by the luminance
energy = spd * (luminance / ieLuminanceFromEnergy(spd.', wave));   % W m^-2 sr^-1 nm^-1
q = Energy2Quanta(wave, energy);                   % photons m^-2 s^-1 sr^-1 nm^-1
s = pinhole.pigmentAbsorbance(wave, lambdaMax);
lit = log10(trapz(wave, q .* s) / trapz(wave, s));
info = struct('wave_nm', wave, 'energy', energy, 'photons', q, 'comment', string(comment));
end
