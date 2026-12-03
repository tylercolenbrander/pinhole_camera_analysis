function r = rectangleReference(w, h, L, dObj, waveNM)
%RECTANGLEREFERENCE Independent MTF50 of a rectangular pinhole, along x and y.
%
%   r = rectangleReference(w, h, L, dObj, waveNM)
%
%   A reference for validating non-circular pinholes in the Pinhole
%   Explorer (docs/validation-procedure.md, Level 6).  Base MATLAB only: no
%   ISETCam, no FFTs, no grids.
%
%   For a rectangle of width w (x) and height h (y), the pupil and the
%   quadratic phase exp(i pi |xi|^2/(lambda Leff)) both separate into x and
%   y, so the OTF is a product of two 1-D OTFs.  Along one axis, at shift
%   s = lambda L f (0 <= s <= w), the autocorrelation integral is
%
%     OTF(s) = (1/w) int_{-(w-s)/2}^{(w-s)/2} cos(2 pi s u/(lambda Leff)) du
%            = (1 - s/w) sinc(s (w - s)/(lambda Leff)),   sinc(x) = sin(pi x)/(pi x)
%
%   with 1/Leff = 1/L + 1/dObj (paraxial, as in the app).  MTF along x is
%   |OTF| with width w; along y, with height h.  The in-focus limit
%   (Fraunhofer) is the triangle 1 - s/w, so MTF50 -> w/(2 lambda L).
%
%   Inputs
%     w, h   - Width and height of the rectangle (m)
%     L      - Pinhole-to-image distance (m)
%     dObj   - Object distance (m); Inf allowed
%     waveNM - Wavelength (nm)
%
%   Output struct r (frequencies in cycles/mm)
%     mtf50x, mtf50y - First frequency where the MTF along x (y) falls to 0.5
%     openArea       - w*h (m^2)
%
%   See also run_independent_checks, pinholeReference.

arguments
    w      (1,1) double {mustBePositive}
    h      (1,1) double {mustBePositive}
    L      (1,1) double {mustBePositive}
    dObj   (1,1) double {mustBePositive}
    waveNM (1,1) double {mustBePositive}
end

lambda = waveNM * 1e-9;
Leff = 1 / (1/L + 1/dObj);
r.mtf50x = mtf50(w, lambda, L, Leff);
r.mtf50y = mtf50(h, lambda, L, Leff);
r.openArea = w * h;
end

function f50 = mtf50(width, lambda, L, Leff)
%MTF50 First crossing of 0.5 by |OTF| along one axis (cycles/mm).
mtf = @(f) abs(otf1(lambda * L * f, width, lambda, Leff));
fMax = width / (lambda * L);                % cutoff (cycles/m)
f = linspace(0, fMax, 20001);
k = find(mtf(f) <= 0.5, 1);                 % first sample at or below 0.5
f50 = fzero(@(x) mtf(x) - 0.5, f([k-1 k])) * 1e-3;
end

function o = otf1(s, width, lambda, Leff)
%OTF1 1-D OTF of a slit with quadratic phase, at shift s (m).
x = s .* (width - s) / (lambda * Leff);
sincx = ones(size(x));
nz = x ~= 0;
sincx(nz) = sin(pi * x(nz)) ./ (pi * x(nz));
o = (1 - s / width) .* sincx;
end
