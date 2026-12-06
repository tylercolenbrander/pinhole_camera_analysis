function [wvf, info] = createWvf(D, L, dObj, waveNM, opts)
%CREATEWVF Build (and compute) an ISETCam wavefront model of a pinhole.
%
%   [wvf, info] = pinhole.createWvf(D, L, dObj, waveNM, Name=Value)
%
%   A pinhole is an aperture with no lens.  Light from a point at distance
%   dObj arrives at the pinhole as a diverging spherical wave.  The image
%   is formed on a plane at distance L.  In the paraxial (Fresnel)
%   approximation the image-plane field is the Fourier transform, scaled
%   by lambda*L, of the pupil times a quadratic phase
%
%       W(r) = (r^2/2) * (1/dObj + 1/L).
%
%   That is exactly what ISETCam's wavefront model computes for a lens of
%   focal length L with (1/L + 1/dObj) diopters of defocus.  So we use
%       focal length    = L
%       pupil diameter  = D
%       defocus         = 1/L + 1/dObj diopters (Zernike OSA j = 4).
%   The defocus term produces the geometric blur, D*(1 + L/dObj); the
%   finite aperture produces diffraction.  Both come out of a single
%   coherent calculation.
%
%   Inputs
%     D      - Pinhole diameter (m)
%     L      - Pinhole-to-image distance (m)
%     dObj   - Object distance (m); Inf allowed
%     waveNM - Wavelength(s) (nm), vector allowed
%
%   Name-Value options
%     NPixels      - Samples per side of the pupil and PSF grids (1024)
%     PupilSamples - Minimum samples across the pinhole at the longest
%                    wavelength (128)
%     FieldFactor  - PSF window is at least this many times the larger of
%                    the geometric blur and the Airy diameter (4)
%     Shape        - Pinhole shape, one of pinhole.aperture("list")
%                    ("circle"). D is the diameter of the circle that
%                    encloses the shape.
%     ShapeFile    - The image for Shape "mask-file"
%     Aperture     - A shape already made by pinhole.aperture (struct);
%                    overrides Shape and ShapeFile (saves re-reading a
%                    file in a sweep)
%     Compute      - Compute the pupil function and PSF (true)
%     MediumIndex  - Refractive index n of the medium filling the whole
%                    light path, object to image (1, air; water about
%                    1.34).  See "Water" below.
%
%   Outputs
%     wvf  - ISETCam wavefront struct (computed if Compute is true).  The
%            PSF sample spacing is the same at every wavelength.
%     info - Struct with fields dx (PSF sample spacing, m),
%            pupilSamples (samples across D at the longest wavelength),
%            defocusDiopters, openArea (open area of the shape, m^2),
%            minOpeningSamples (samples across the narrowest opening),
%            aperture (the pinhole.aperture struct).
%
%   Sampling.  The PSF spacing dx is chosen per pinhole so that both
%   (a) the pinhole spans at least PupilSamples pupil samples, and
%   (b) the PSF window N*dx is at least FieldFactor times the blur.
%   For a non-circular shape the diffraction blur is that of its narrowest
%   opening (a slit spreads light across its width), so the window is
%   sized from that width.
%   Condition (b) also keeps the defocus phase from aliasing in the pupil.
%   For every shape the pupil must then fit in half the grid, or the PSF
%   is cut off or aliased (pinhole:createWvf:grid).  Condition (b) alone
%   puts about 4*D^2/(lambda*L) samples across the pinhole, so a large
%   pinhole close to the image cannot be computed this way;
%   pinhole.pupilMTF computes its MTF directly.
%
%   Water.  In a medium of index n the Fresnel field on the image plane is
%   FT[P(xi) exp(i*pi*n*xi^2*(1/L + 1/dObj)/lambda)] at frequency
%   n*x/(lambda*L).  That is the vacuum calculation with the distances
%   L/n and dObj/n, at the same image-plane position x.  So the wvf is
%   built with those reduced distances and the vacuum wavelengths (the
%   light spectra keep their meaning), and the PSF comes out on the real
%   image plane, in meters.  This does not hold for ISETCam's scene
%   rendering, which sets the image size from the focal length; see
%   pinhole.renderScene.
%
%   See also pinhole.theory, pinhole.psfMetrics, pinhole.pupilMTF, wvfCreate,
%   wvfCompute.

arguments
    D      (1,1) double {mustBePositive}
    L      (1,1) double {mustBePositive}
    dObj   (1,1) double {mustBePositive}
    waveNM (1,:) double {mustBePositive}
    opts.NPixels      (1,1) double {mustBeInteger, mustBePositive} = 1024
    opts.PupilSamples (1,1) double {mustBePositive} = 128
    opts.FieldFactor  (1,1) double {mustBePositive} = 4
    opts.Shape        (1,1) string = "circle"
    opts.ShapeFile    (1,1) string = ""
    opts.Aperture     struct = struct([])
    opts.Compute      (1,1) logical = true
    opts.MediumIndex  (1,1) double {mustBeGreaterThanOrEqual(opts.MediumIndex, 1)} = 1
end

% Reduced distances: the vacuum calculation that equals the one in the medium.
L    = L / opts.MediumIndex;
dObj = dObj / opts.MediumIndex;

N      = opts.NPixels;
lamMax = max(waveNM) * 1e-9;           % m
t      = pinhole.theory(D, L, dObj, max(waveNM));
ap     = opts.Aperture;
if isempty(ap)
    ap = pinhole.aperture(opts.Shape, File=opts.ShapeFile);
end
% Diffraction blur of the narrowest opening (the Airy diameter for a circle)
airyNarrow = t.airyDiam / ap.minWidthFraction;

% PSF sample spacing that satisfies both sampling conditions.
dxPupil  = opts.PupilSamples * lamMax * L / (D * N);
dxWindow = opts.FieldFactor * max(t.geomBlur, airyNarrow) / N;
dx       = max(dxPupil, dxWindow);

defocusD = 1/L + 1/dObj;
Dmm      = D * 1e3;

wvf = wvfCreate('name', sprintf('pinhole D=%.0fum', D*1e6), ...
    'measured pupil', Dmm, ...
    'calc pupil size', Dmm, ...
    'measured wl', max(waveNM), ...
    'calc wavelengths', waveNM(:), ...
    'spatial samples', N, ...
    'lca method', 'none');
wvf = wvfSet(wvf, 'focal length', L, 'm');
wvf = wvfSet(wvf, 'zcoeffs', wvfDefocusDioptersToMicrons(defocusD, Dmm), 'defocus');

% With the 'psf' sample-interval domain the PSF spacing is
% lambdaMeasured * f / refPupilPlaneSize at every wavelength.
wvf = wvfSet(wvf, 'ref pupil plane size', (lamMax*1e3) * (L*1e3) / (dx*1e3));

info.dx                = dx;
info.pupilSamples      = D * N * dx / (lamMax * L);
info.defocusDiopters   = defocusD;
info.openArea          = ap.openFraction * D^2;
info.minOpeningSamples = ap.minWidthFraction * info.pupilSamples;
info.aperture          = ap;

if info.pupilSamples > N/2
    error('pinhole:createWvf:grid', ['The pinhole spans %.0f of %d grid samples, more ' ...
        'than half the grid, so its PSF would be cut off or aliased. This happens ' ...
        'when the pinhole is large for its distance to the image (D^2/(lambda L) ' ...
        'large) or its narrowest opening is small. Use a larger grid (NPixels), a ' ...
        'smaller pinhole or a longer image distance.'], info.pupilSamples, N);
end
if opts.Compute
    wvf = wvfCompute(wvf, 'aperture', ap.isetcamMask);
end
end
