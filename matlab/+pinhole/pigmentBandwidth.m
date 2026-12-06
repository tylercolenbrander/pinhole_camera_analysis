function b = pigmentBandwidth(lambdaMax)
%PIGMENTBANDWIDTH Effective spectral width of a visual pigment (nm).
%
%   b = pinhole.pigmentBandwidth(lambdaMax)
%
%   The integral of the normalized absorbance over wavelength,
%   b = int s(lambda) dlambda (pinhole.pigmentAbsorbance, alpha band).
%   A receptor under a spectral photon radiance q(lambda) absorbs in
%   proportion to int q s dlambda = q_eff * b, where q_eff is the
%   absorbance-weighted mean of q.  For light that is flat across the
%   band, q_eff is q at the peak, which is how pinhole.photonLimit turns
%   lit (per nm) into photons.
%
%   Input
%     lambdaMax - Wavelength of peak absorbance (nm)
%
%   Output
%     b - Effective bandwidth (nm)
%
%   See also pinhole.pigmentAbsorbance, pinhole.lampLit, pinhole.nautilus.

arguments
    lambdaMax (1,1) double {mustBeBetween(lambdaMax, 350, 700)}
end
w = 300:0.25:1000;                    % the alpha band is negligible beyond
b = trapz(w, pinhole.pigmentAbsorbance(w, lambdaMax));
end
