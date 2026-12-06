function t = theory(D, L, dObj, waveNM, opts)
%THEORY Closed-form pinhole blur sizes and candidate "best" diameters.
%
%   t = pinhole.theory(D, L, dObj, waveNM)
%   t = pinhole.theory(D, L, dObj, waveNM, MediumIndex=n)
%
%   Name-Value input
%     MediumIndex - Refractive index n of the medium that fills the whole
%                   light path, object to image (1, air). Water is about
%                   1.34. Every formula then uses the wavelength in the
%                   medium, lambda/n; waveNM stays the vacuum wavelength.
%
%   Inputs (implicit expansion applies, so any mix of scalars and
%   compatible arrays works):
%     D      - Pinhole diameter (m)
%     L      - Pinhole-to-image distance (m)
%     dObj   - Object distance from the pinhole (m); Inf allowed
%     waveNM - Wavelength (nm)
%
%   Output struct t (all lengths in meters, measured on the image plane):
%     geomBlur     - Geometric blur diameter, D*(1 + L/dObj). The shadow of
%                    the pinhole cast by a point source at dObj.
%     airyDiam     - Airy disk diameter (to the first zero), 2.44*lambda*L/D.
%                    Fraunhofer approximation; this is the quantity used in
%                    FISE Section 9.3.3 and fise_diffraction.
%     crossoverD   - Diameter where geomBlur == airyDiam:
%                    sqrt(2.44*lambda*L / (1 + L/dObj)).
%                    For dObj = Inf this is 1.56*sqrt(lambda*L).
%     rayleighD    - Lord Rayleigh's rule, 1.9*sqrt(lambda*L).
%     peakGainD    - Diameter that maximizes on-axis image irradiance,
%                    2*sqrt(lambda*Leff): the pinhole passes exactly the
%                    first Fresnel zone.
%     peakNormD    - Diameter that maximizes peak irradiance per unit of
%                    transmitted power, 2*sqrt(2*x0/pi * lambda*Leff),
%                    x0 = 1.1656 (root of tan(x) = 2x); about 1.72*sqrt(lambda*Leff).
%     Leff         - Effective distance 1/(1/L + 1/dObj). The pinhole phase
%                    term depends on L and dObj only through this value.
%     fresnelNum   - Fresnel number (D/2)^2 / (lambda*Leff).
%
%   Derivation of peakGainD and peakNormD: in the paraxial (Fresnel)
%   approximation the on-axis image field from a circular pinhole of radius
%   a is proportional to sin(pi*a^2/(2*lambda*Leff)), so the on-axis
%   irradiance is I0 ~ sin^2(pi*a^2/(2*lambda*Leff)).
%
%   See also pinhole.createWvf, pinhole.psfMetrics, fise_diffraction.

arguments
    D      double {mustBePositive}
    L      double {mustBePositive}
    dObj   double {mustBePositive}
    waveNM double {mustBePositive}
    opts.MediumIndex (1,1) double {mustBeGreaterThanOrEqual(opts.MediumIndex, 1)} = 1
end

lambda = waveNM * 1e-9 / opts.MediumIndex;   % wavelength in the medium
invLeff = 1./L + 1./dObj;           % diopters
x0 = fzero(@(x) tan(x) - 2*x, 1.1); % 1.1656, root of tan(x) = 2x

t.geomBlur   = D .* (1 + L./dObj);
t.airyDiam   = 2.44 * lambda .* L ./ D;
t.crossoverD = sqrt(2.44 * lambda .* L ./ (1 + L./dObj));
t.rayleighD  = 1.9 * sqrt(lambda .* L);
t.Leff       = 1 ./ invLeff;
t.peakGainD  = 2 * sqrt(lambda .* t.Leff);
t.peakNormD  = 2 * sqrt(2*x0/pi * lambda .* t.Leff);
t.fresnelNum = (D/2).^2 ./ (lambda .* t.Leff);
end
