function r = pinholeReference(D, L, dObj, waveNM, opts)
%PINHOLEREFERENCE Independent pinhole metrics: no ISETCam, no FFTs, no grids.
%
%   r = pinholeReference(D, L, dObj, waveNM)
%   r = pinholeReference(D, L, dObj, waveNM, PSF=false)   % MTF only (fast)
%
%   A reference for validating the Pinhole Explorer (docs/validation-procedure.md).
%   It uses only base MATLAB and methods that differ from the app's:
%
%   PSF: direct numerical Fresnel integral of a circular pinhole of radius
%   a = D/2, for a point source at dObj and an image plane at L
%   (paraxial, as in the app):
%
%     I(r)/Iinc = | (2 pi/(lambda L)) int_0^a exp(i pi rho^2/(lambda Leff))
%                   J0(2 pi rho r/(lambda L)) rho drho |^2
%
%   with 1/Leff = 1/L + 1/dObj.  On axis this is the closed form
%   (Leff/L)^2 4 sin^2(pi a^2/(2 lambda Leff)).  The total power is
%   Iinc*pi*a^2 exactly (Parseval), which normalizes the encircled energy.
%
%   MTF: the incoherent OTF is the autocorrelation of the pupil function
%   P(xi) exp(i pi |xi|^2/(lambda Leff)) at shift s = lambda L f.  For a
%   circle the quadratic phase reduces the 2-D overlap integral to 1-D:
%
%     OTF(f) = (1/(pi a^2)) int_{-(a-s/2)}^{a-s/2} 2 sqrt(a^2 - (|u|+s/2)^2)
%              cos(2 pi s u/(lambda Leff)) du,    MTF = |OTF|
%
%   Inputs
%     D, L, dObj - Pinhole diameter, pinhole-to-image distance, object
%                  distance (m); dObj may be Inf
%     waveNM     - Wavelength (nm), one value (no broadband here)
%     PSF        - Compute the PSF-based metrics (true); false skips them
%
%   Output struct r (lengths in m, frequencies in cycles/mm)
%     geomBlur, airyDiam, crossoverD, rayleighD, oneZoneD, Leff,
%     fresnelNumber                     - closed forms
%     axialGainExact                    - closed-form on-axis gain
%     mtf50, mtfCutoff                  - from the OTF integral
%     axialGain, peakGain, ee50         - from the PSF integral (PSF=true)
%
%   Accuracy: the PSF integral uses a midpoint rule fine enough for the
%   oscillations of the integrand; r.axialGain vs r.axialGainExact shows
%   its error.  The OTF integral is adaptive (integral, RelTol 1e-10).
%
%   See also run_independent_checks.

arguments
    D      (1,1) double {mustBePositive}
    L      (1,1) double {mustBePositive}
    dObj   (1,1) double {mustBePositive}
    waveNM (1,1) double {mustBePositive}
    opts.PSF (1,1) logical = true
end

lambda = waveNM * 1e-9;
a      = D / 2;
Leff   = 1 / (1/L + 1/dObj);

% --- Closed forms ----------------------------------------------------------
r.geomBlur       = D * (1 + L/dObj);
r.airyDiam       = 2.44 * lambda * L / D;
r.crossoverD     = sqrt(2.44 * lambda * L / (1 + L/dObj));
r.rayleighD      = 1.9 * sqrt(lambda * L);
r.oneZoneD       = 2 * sqrt(lambda * Leff);
r.Leff           = Leff;
r.fresnelNumber  = a^2 / (lambda * Leff);
r.axialGainExact = (Leff/L)^2 * 4 * sin(pi * a^2 / (2 * lambda * Leff))^2;

% --- MTF from the pupil autocorrelation -------------------------------------
fc = D / (lambda * L);                       % cutoff, cycles/m
otf = @(f) otfDefocusedCircle(f, a, lambda, L, Leff);
f  = linspace(0, fc, 600);
m  = arrayfun(otf, f);
k  = find(m <= 0.5, 1);
if isempty(k)
    r.mtf50 = NaN;
else
    r.mtf50 = fzero(@(x) otf(x) - 0.5, [f(k-1) f(k)]) * 1e-3;
end
r.mtfCutoff = fc * 1e-3;

if ~opts.PSF
    return
end

% --- PSF from the Fresnel integral --------------------------------------------
blur = max(r.geomBlur, r.airyDiam);
rMax = 1.5 * blur;
rr   = linspace(0, rMax, 1500);
% Oscillations of the integrand across the pinhole: Bessel cycles plus zones
cycles = a * rMax / (lambda * L) + r.fresnelNumber;
nRho   = max(4000, ceil(60 * cycles));
rho    = ((1:nRho) - 0.5) / nRho * a;        % midpoint rule
q      = exp(1i * pi * rho.^2 / (lambda * Leff)) .* rho * (a / nRho);

U = zeros(size(rr));
chunk = max(1, floor(4e6 / nRho));
for i0 = 1:chunk:numel(rr)
    idx = i0:min(i0 + chunk - 1, numel(rr));
    J = besselj(0, 2 * pi * rr(idx)' * rho / (lambda * L));
    U(idx) = (2 * pi / (lambda * L)) * (J * q.');
end
I = abs(U).^2;                               % I(r) / Iinc

r.axialGain = I(1);
r.peakGain  = max(I);
ee = cumtrapz(rr, 2 * pi * rr .* I) / (pi * a^2);
k  = find(ee >= 0.5, 1);
if isempty(k)
    error('pinholeReference:range', 'EE50 lies beyond 1.5x the blur; widen rMax.');
end
r.ee50 = 2 * (rr(k-1) + (0.5 - ee(k-1)) * (rr(k) - rr(k-1)) / (ee(k) - ee(k-1)));
end

function m = otfDefocusedCircle(f, a, lambda, L, Leff)
%OTFDEFOCUSEDCIRCLE |OTF| of a circular pupil with quadratic phase, at f (cycles/m).
s = lambda * L * f;                          % pupil shift
if s >= 2 * a
    m = 0;
    return
end
k  = 2 * pi * s / (lambda * Leff);
um = a - s/2;
g  = @(u) 2 * sqrt(max(a^2 - (u + s/2).^2, 0)) .* cos(k * u);
m  = abs(2 * integral(g, 0, um, 'RelTol', 1e-10, 'AbsTol', 1e-16)) / (pi * a^2);
end
