function m = psfMetrics(psf, dx, D, opts)
%PSFMETRICS Sharpness metrics of a sampled point spread function.
%
%   m = pinhole.psfMetrics(psf, dx, D)
%   m = pinhole.psfMetrics(psf, dx, D, OpenArea=A)
%
%   Inputs
%     psf - Square matrix, the PSF sampled on a uniform grid (any scale)
%     dx  - Sample spacing of the PSF on the image plane (m)
%     D   - Pinhole size (m): the diameter of the circle enclosing it
%
%   Name-Value inputs
%     OpenArea - Open area of the pinhole (m^2), for the gains. Default
%                pi*D^2/4 (a circle). For other shapes use the area
%                pinhole.createWvf returns (info.openArea).
%
%   Output struct m
%     mtf50     - Spatial frequency where the radially averaged MTF first
%                 falls to 0.5 (cycles/mm on the image plane). Higher is
%                 sharper.
%     ee50      - Diameter of the circle (centered on the PSF centroid)
%                 that contains 50% of the energy (m). Smaller is sharper.
%     peakNorm  - Peak of the unit-volume PSF (1/m^2): peak irradiance per
%                 watt passing through the pinhole.
%     peakGain  - Peak image irradiance divided by the irradiance arriving
%                 at the pinhole, peakNorm * OpenArea.
%     axialGain - Same as peakGain but evaluated at the center sample (the
%                 optical axis).  Differs from peakGain when the pinhole
%                 holds about two Fresnel zones and the center goes dark.
%                 Rayleigh's "brightest point image" criterion maximizes this.
%     freq      - Radial frequency samples (cycles/mm)
%     mtf       - Radially averaged MTF at freq (MTF(0) = 1)
%     mtf50x, mtf50y - MTF50 along the x (horizontal) and y (vertical)
%                 frequency axes (cycles/mm): mtf50x measures how well
%                 vertical lines are resolved.  Equal for a circle; they
%                 differ for a slit or bar.
%     mtfX, mtfY - MTF along those axes at freq
%
%   The MTF is radially averaged so that the same code works for pinholes
%   that are not circular.  For non-circular PSFs mtf50 is an
%   orientation-averaged value.
%
%   See also pinhole.createWvf, pinhole.bestDiameter.

arguments
    psf (:,:) double {mustBeNonnegativeIsh}
    dx  (1,1) double {mustBePositive}
    D   (1,1) double {mustBePositive}
    opts.OpenArea (1,1) double = NaN     % NaN: a circle of diameter D
end
area = opts.OpenArea;
if isnan(area)
    area = pi * D^2 / 4;
elseif ~(area > 0)
    error('pinhole:psfMetrics:openArea', 'OpenArea must be positive (got %g).', area);
end

n = size(psf, 1);
if size(psf, 2) ~= n
    error('pinhole:psfMetrics:notSquare', 'psf must be square.');
end
psf = max(psf, 0);
psf = psf / sum(psf(:));

% --- Peak ------------------------------------------------------------
m.peakNorm = max(psf(:)) / dx^2;
m.peakGain = m.peakNorm * area;
c = floor(n/2) + 1;
m.axialGain = psf(c, c) / dx^2 * area;

% --- Encircled energy --------------------------------------------------
idx = (1:n) - (floor(n/2) + 1);
[X, Y] = meshgrid(idx * dx);
cx = sum(psf(:) .* X(:));
cy = sum(psf(:) .* Y(:));
r  = hypot(X(:) - cx, Y(:) - cy);
[rs, order] = sort(r);
ee = cumsum(psf(order));
m.ee50 = 2 * interpFirstCrossing(rs, ee, 0.5, 'up');

% --- Radially averaged MTF ---------------------------------------------
otf = abs(fftshift(fft2(psf)));
otf = otf / otf(floor(n/2) + 1, floor(n/2) + 1);
df  = 1 / (n * dx);                     % cycles/m per sample
[FX, FY] = meshgrid(idx * df);
fr   = hypot(FX, FY);
bin  = round(fr / df) + 1;              % radial bins of width df
nBin = floor(n/2);                      % up to Nyquist
ok   = bin <= nBin;
mtf  = accumarray(bin(ok), otf(ok), [nBin 1], @mean);
freq = (0:nBin-1)' * df;

m.freq  = freq * 1e-3;                  % cycles/mm
m.mtf   = mtf;
m.mtf50 = interpFirstCrossing(m.freq, mtf, 0.5, 'down');

% --- MTF along the x and y frequency axes ---------------------------------
c0 = floor(n/2) + 1;
m.mtfX = reshape(otf(c0, c0:c0 + nBin - 1), [], 1);
m.mtfY = reshape(otf(c0:c0 + nBin - 1, c0), [], 1);
m.mtf50x = interpFirstCrossing(m.freq, m.mtfX, 0.5, 'down');
m.mtf50y = interpFirstCrossing(m.freq, m.mtfY, 0.5, 'down');
end

function x0 = interpFirstCrossing(x, y, level, direction)
%INTERPFIRSTCROSSING Linear interpolation at the first crossing of level.
switch direction
    case 'up',   k = find(y >= level, 1);
    case 'down', k = find(y <= level, 1);
end
if isempty(k) || k == 1
    x0 = NaN;   % never crosses, or crosses before the first sample
    return
end
x0 = x(k-1) + (level - y(k-1)) * (x(k) - x(k-1)) / (y(k) - y(k-1));
end

function mustBeNonnegativeIsh(a)
%MUSTBENONNEGATIVEISH Allow tiny negative values from FFT round-off.
if any(a(:) < -1e-6 * max(abs(a(:))))
    error('pinhole:psfMetrics:negative', 'psf has significant negative values.');
end
end
