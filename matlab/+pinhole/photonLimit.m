function p = photonLimit(freq, mtf, openArea, L, radiance, opts)
%PHOTONLIMIT The finest grating an eye can detect when photon noise limits it.
%
%   p = pinhole.photonLimit(freq, mtf, openArea, L, radiance, Name=Value)
%
%   A receptor of diameter d on the image plane, behind a pinhole of open
%   area A at distance L, looking at an extended scene of photon radiance
%   R, catches on average
%
%       N = R * A * (pi*d^2/4) / L^2 * dt * eta
%
%   photons in one integration time dt (eta: the fraction of the photons
%   reaching it that it uses).  Photon (shot) noise is sqrt(N).  A grating
%   of contrast C reaches the receptors with modulation
%   C * MTF_optics * MTF_receptor, so its signal is that times N.  It is
%   detectable while the signal is at least k noise standard deviations:
%
%       MTF_optics(f) * MTF_receptor(f) >= k / (C * sqrt(N)).
%
%   The cutoff is the first frequency where the product falls below that
%   threshold (Snyder 1977; Land & Nilsson, Animal Eyes), or its first null
%   (first local minimum) if that comes sooner.  Past the null the MTF of a
%   large pinhole rises again, but those gratings are seen with reversed
%   contrast (spurious resolution); in bright light, when a null does not
%   quite reach the threshold, counting them would make the cutoff jump
%   from lobe to lobe.  MTF_receptor is that of a uniform disk of diameter
%   d, |2 J1(pi d f) / (pi d f)|.
%   Only k/C and the product R*A*d^2*dt*eta enter, so a change in any of
%   them is the same as a change in light level.
%
%   Inputs (SI)
%     freq     - Spatial frequencies on the image plane (cycles/m), row,
%                increasing, starting at 0
%     mtf      - Optics MTF at freq (MTF(0) = 1); radially averaged for a
%                pinhole that is not circular (pinhole.psfMetrics)
%     openArea - Open area of the pinhole (m^2)
%     L        - Pinhole-to-image distance (m), the real distance (in water
%                too: rays go straight through a uniform medium)
%     radiance - Photon radiance of the scene in the band the receptor
%                absorbs (photons m^-2 s^-1 sr^-1), scalar or vector
%
%   Name-Value inputs
%     ReceptorDiameter - d (m). Default 5e-6.
%     IntegrationTime  - dt (s). Default 0.05.
%     Efficiency       - eta, absorbed fraction times transduction
%                        efficiency (0-1]. Default 0.4.
%     Contrast         - C, Michelson contrast of the grating (0-1].
%                        Default 1.
%     Threshold        - k, noise standard deviations needed to see it.
%                        Default 1.
%
%   Output struct p (one entry per radiance)
%     photons         - N, mean photons per receptor per integration time
%     threshold       - k / (C sqrt(N)), the modulation needed
%     cutoff          - Finest detectable frequency (cycles/m on the image
%                       plane); 0 when even f = 0 is not detectable
%     null            - First null of MTF_optics * MTF_receptor (cycles/m;
%                       Inf if there is none), the most cutoff can be
%     cutoffPerDegree - The same in cycles per degree of visual angle:
%                       cutoff * L * pi/180 (one degree spans L*pi/180 on
%                       the image plane)
%
%   See also pinhole.psfMetrics, pinhole.nautilus, pinhole.api.photonCase.

arguments
    freq     (1,:) double {mustBeNonnegative}
    mtf      (1,:) double
    openArea (1,1) double {mustBePositive}
    L        (1,1) double {mustBePositive}
    radiance (1,:) double {mustBeNonnegative}
    opts.ReceptorDiameter (1,1) double {mustBePositive} = 5e-6
    opts.IntegrationTime  (1,1) double {mustBePositive} = 0.05
    opts.Efficiency       (1,1) double {mustBeBetween(opts.Efficiency, 0, 1, "openleft")} = 0.4
    opts.Contrast         (1,1) double {mustBeBetween(opts.Contrast, 0, 1, "openleft")} = 1
    opts.Threshold        (1,1) double {mustBePositive} = 1
end
if numel(mtf) ~= numel(freq)
    error('pinhole:photonLimit:size', 'freq and mtf must have the same length.');
end

d = opts.ReceptorDiameter;
x = pi * d * freq;
receptor = ones(size(x));
receptor(x > 0) = abs(2 * besselj(1, x(x > 0)) ./ x(x > 0));
total = mtf .* receptor;

p.photons   = radiance * openArea * (pi * d^2 / 4) / L^2 * opts.IntegrationTime * opts.Efficiency;
p.threshold = opts.Threshold ./ (opts.Contrast * sqrt(p.photons));
p.null      = firstNull(freq, total);
p.cutoff    = min(arrayfun(@(t) firstCrossing(freq, total, t), p.threshold), p.null);
p.cutoffPerDegree = p.cutoff * L * pi / 180;
end

function f = firstCrossing(freq, m, t)
%FIRSTCROSSING First frequency where m falls below t (linear interpolation).
k = find(m < t, 1);
if isempty(k)
    f = freq(end);              % never below: the cutoff is past the last sample
elseif k == 1
    f = 0;                      % not even a uniform field is detectable
else
    f = freq(k-1) + (m(k-1) - t) / (m(k-1) - m(k)) * (freq(k) - freq(k-1));
end
end

function f0 = firstNull(freq, m)
%FIRSTNULL First local minimum of m, refined where the two flanks meet.
%   The flanks are the lines through the two samples on each side of the
%   lowest sample; their crossing is kept between the neighboring samples.
n = numel(m);
i = find(m(2:n-1) < m(1:n-2) & m(2:n-1) <= m(3:n), 1) + 1;
if isempty(i)
    f0 = Inf;
    return
end
f0 = freq(i);
if i >= 3 && i <= n - 2
    sL = (m(i-1) - m(i-2)) / (freq(i-1) - freq(i-2));
    sR = (m(i+2) - m(i+1)) / (freq(i+2) - freq(i+1));
    if sL < 0 && sR > 0
        f = (m(i+1) - m(i-1) + sL * freq(i-1) - sR * freq(i+1)) / (sL - sR);
        f0 = min(max(f, freq(i-1)), freq(i+1));
    end
end
end
