function [psf, weights] = broadbandPSF(wvf, spectrumName)
%BROADBANDPSF Luminance-weighted PSF of a multi-wavelength pinhole wvf.
%
%   [psf, weights] = pinhole.broadbandPSF(wvf, spectrumName)
%
%   Combines the per-wavelength PSFs of a computed wvf (all on the same
%   spatial grid; see pinhole.createWvf) into one broadband PSF:
%
%       psf = sum_lambda w(lambda) * psf_lambda,   sum(w) = 1
%       w(lambda) ~ E(lambda) * V(lambda)
%
%   where E is the source spectral power (energy units) and V is the CIE
%   photopic luminosity function.  Each psf_lambda has unit volume (the
%   same power passes the pinhole at every wavelength for an
%   equal-energy source), so psf is the luminance point spread.
%
%   Inputs
%     wvf          - Computed wvf with one or more calc wavelengths
%     spectrumName - 'EE' (equal energy, default), or any illuminant name
%                    accepted by illuminantCreate, e.g. 'tungsten', 'D65'
%
%   Outputs
%     psf     - Broadband PSF (unit volume)
%     weights - Normalized weights, one per wavelength
%
%   See also pinhole.createWvf, ieReadSpectra, illuminantCreate.

arguments
    wvf          (1,1) struct
    spectrumName (1,:) char = 'EE'
end

waveNM = wvfGet(wvf, 'calc wave');
V = ieReadSpectra('luminosity', waveNM);
if strcmpi(spectrumName, 'EE')
    E = ones(size(V));
else
    illum = illuminantCreate(spectrumName, waveNM);
    E = illuminantGet(illum, 'energy');
end

weights = E(:) .* V(:);
weights = weights / sum(weights);

psf = 0;
for ii = 1:numel(waveNM)
    p = wvfGet(wvf, 'psf', waveNM(ii));
    psf = psf + weights(ii) * p / sum(p(:));
end
end
