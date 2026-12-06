function m = pupilMTF(mask, D, L, dObj, waveNM, opts)
%PUPILMTF MTF of a pinhole computed straight from its shape, for any size.
%
%   m = pinhole.pupilMTF(mask, D, L, dObj, waveNM)
%   m = pinhole.pupilMTF(..., Name=Value)
%
%   The same paraxial (Fresnel) optics as pinhole.createWvf, computed a
%   different way, so that it works for pinholes too large for a wavefront
%   grid.  The OTF is the autocorrelation of the pupil A(xi) carrying the
%   quadratic phase exp(i*pi*a*|xi|^2), a = (1/L + 1/dObj)/lambda:
%
%     OTF(f) = (1/area) * integral A(xi) A(xi - s) exp(i*2*pi*a*s.xi) dxi,
%     s = lambda*L*f   (up to a constant phase).
%
%   In units of D the phase across the pinhole is 2*pi*F*sigma.u, with
%   F = a*D^2 and sigma = s/D, and F*sigma = f*D*(1 + L/dObj) is the number
%   of cycles it makes across the pinhole.  At the frequencies a
%   photon-noise limit cares about that is a few cycles, so a coarse
%   sampling of the shape gives the integral accurately however large F is.
%   A wavefront grid, which must sample the whole quadratic phase, needs
%   about 4F samples across the pinhole (pinhole:createWvf:grid).
%
%   The frequencies run from 0 to the diffraction cutoff D/(lambda*L), or
%   to where the phase makes MaxCycles cycles across the pinhole if that
%   comes first.  Beyond about MaxCycles cycles the coarse sampling of
%   the phase is no longer accurate.  They are spaced more finely at low
%   frequency, where the photon-noise limit of a large pinhole lies.
%
%   Inputs
%     mask   - The shape, a square image (logical, or open fraction 0-1)
%              spanning D x D, row 1 at the top: pinhole.aperture's mask
%     D      - Pinhole size (m): the diameter of the circle enclosing it
%     L      - Pinhole-to-image distance (m)
%     dObj   - Object distance (m); Inf allowed
%     waveNM - Wavelength in vacuum (nm), one value
%
%   Name-Value inputs
%     MediumIndex  - Refractive index n of the medium filling the light
%                    path (1). The wavelength there is waveNM/n.
%     Samples      - The mask is resampled to Samples x Samples (256)
%     NAngles      - Directions of the grating, evenly over 180 degrees,
%                    that are averaged (12); 1 (the x direction) is enough
%                    for a circle
%     NFrequencies - Number of frequencies (256)
%     MaxCycles    - Most phase cycles across the pinhole (32); keep it
%                    at or below Samples/8
%
%   Output struct m
%     freq       - Frequencies on the image plane (cycles/m), column, from 0
%     mtf        - MTF averaged over the directions, as pinhole.psfMetrics
%                  averages over rings (MTF(0) = 1), column
%     mtfByAngle - MTF for each direction, (iFreq, iAngle)
%     angles     - The directions (rad from the x axis), row
%     fresnel    - F = D^2 (1/L + 1/dObj) / (lambda/n)
%
%   See also pinhole.createWvf, pinhole.psfMetrics, pinhole.photonLimit,
%   pinhole.aperture.

arguments
    mask   (:,:) {mustBeNumericOrLogical, mustBeSquareMask}
    D      (1,1) double {mustBePositive}
    L      (1,1) double {mustBePositive}
    dObj   (1,1) double {mustBePositive}
    waveNM (1,1) double {mustBePositive}
    opts.MediumIndex  (1,1) double {mustBeGreaterThanOrEqual(opts.MediumIndex, 1)} = 1
    opts.Samples      (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(opts.Samples, 16)} = 256
    opts.NAngles      (1,1) double {mustBeInteger, mustBePositive} = 12
    opts.NFrequencies (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(opts.NFrequencies, 2)} = 256
    opts.MaxCycles    (1,1) double {mustBePositive} = 32
end
M = opts.Samples;
maxCycles = opts.MaxCycles;
lambda = waveNM * 1e-9 / opts.MediumIndex;      % wavelength in the medium (m)
F = D^2 * (1/L + 1/dObj) / lambda;

% The shape on an M x M grid (open fraction per sample), in units of D:
% x right, y up, origin at the center.
A = min(max(imresize(double(mask), [M M], 'box'), 0), 1);
open = find(A > 0);
[r, c] = ind2sub([M M], open);
a0 = A(open);
pad = M + 2;                                     % shifts reach M samples
Ap = zeros(M + 2*pad);
Ap(pad + (1:M), pad + (1:M)) = A;
nP = size(Ap, 1);

% Shifts sigma = s/D: finer at low frequency (quadratic spacing).
sigmaMax = min(1, maxCycles / F);
sigma = sigmaMax * linspace(0, 1, opts.NFrequencies)'.^2;
angles = (0:opts.NAngles - 1) * pi / opts.NAngles;

otf = zeros(numel(sigma), numel(angles));
norm0 = sum(a0.^2);                              % the autocorrelation at 0
uAxis = ((1:M)' - (M + 1)/2) / M;              % column -> x, and row -> -y
for iA = 1:numel(angles)
    ex = cos(angles(iA)); ey = sin(angles(iA));
    for iS = 1:numel(sigma)
        % exp(i 2 pi F sigma (ux ex + uy ey)), split into its x and y parts
        w = 2i * pi * F * sigma(iS);
        px = exp(w * ex * uAxis);
        py = exp(-w * ey * uAxis);
        phase = px(c) .* py(r);
        % A(u - sigma*e) by bilinear interpolation: column c - sigma*ex*M,
        % row r + sigma*ey*M (rows run down).
        cs = c + pad - sigma(iS) * ex * M;
        rs = r + pad + sigma(iS) * ey * M;
        c0 = floor(cs); fc = cs - c0;
        r0 = floor(rs); fr = rs - r0;
        k = r0 + (c0 - 1) * nP;
        shifted = (1 - fr) .* (1 - fc) .* Ap(k) + fr .* (1 - fc) .* Ap(k + 1) + ...
            (1 - fr) .* fc .* Ap(k + nP) + fr .* fc .* Ap(k + nP + 1);
        otf(iS, iA) = abs(sum(a0 .* shifted .* phase)) / norm0;
    end
end

m.freq       = sigma * D / (lambda * L);
m.mtf        = mean(otf, 2);
m.mtfByAngle = otf;
m.angles     = angles;
m.fresnel    = F;
end

function mustBeSquareMask(mask)
%MUSTBESQUAREMASK The shape image must be square, with something open.
if size(mask, 1) ~= size(mask, 2) || ~any(mask(:) > 0)
    error('pinhole:pupilMTF:mask', ...
        'mask must be a square image with at least one open (nonzero) sample.');
end
end
