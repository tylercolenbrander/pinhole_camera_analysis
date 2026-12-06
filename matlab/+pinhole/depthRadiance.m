function lit = depthRadiance(depth, surfaceLit, attenuation)
%DEPTHRADIANCE Daylight radiance at a depth in the sea, in lit.
%
%   lit = pinhole.depthRadiance(depth, surfaceLit, attenuation)
%
%   Light in the sea falls off exponentially with depth (Beer-Lambert):
%   L(z) = L(0) * exp(-Kd z).  In lit (log10 units of photon radiance,
%   Nilsson & Smolka 2021) that is a straight line,
%
%       lit(z) = lit(0) - Kd * z / ln(10).
%
%   A real profile is not exactly exponential; this is an order-of-
%   magnitude estimate for the blue light that reaches deepest.
%
%   Inputs (implicit expansion applies)
%     depth       - Depth below the surface (m)
%     surfaceLit  - Radiance just below the surface (lit: log10 photons
%                   m^-2 s^-1 sr^-1 nm^-1)
%     attenuation - Diffuse attenuation coefficient Kd (1/m), about 0.02 to
%                   0.03 for blue light in the clearest ocean water
%
%   Output
%     lit - Radiance at each depth (lit)
%
%   See also pinhole.nautilus, pinhole.photonLimit.

arguments
    depth       double {mustBeNonnegative}
    surfaceLit  double {mustBeReal}
    attenuation double {mustBePositive}
end
lit = surfaceLit - attenuation .* depth / log(10);
end
