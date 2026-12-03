function [oi, notes] = renderScene(scene, D, L, dObj, opts)
%RENDERSCENE Image a scene through a pinhole with ISETCam's oiCompute.
%
%   [oi, notes] = pinhole.renderScene(scene, D, L, dObj, Shape="circle")
%
%   Inputs
%     scene - ISETCam scene.  Its horizontal field of view is the angle
%             the scene subtends at the pinhole.
%     D     - Pinhole diameter (m)
%     L     - Pinhole-to-image distance (m)
%     dObj  - Physical object distance (m); Inf allowed
%
%   Name-Value options
%     Shape - Pinhole shape, one of pinhole.aperture("list").  Only
%             "circle" is supported here: oiCompute rebuilds the pupil
%             from the f-number, so a non-circular aperture needs a
%             different rendering path (v2).
%
%   Outputs
%     oi    - Optical image on the plane at distance L, cropped to the
%             scene size.  The image width is 2*L*tan(fov/2).
%     notes - String array of sampling warnings (empty when all is well).
%             Each is also issued as a MATLAB warning.
%
%   Geometry.  oiCompute places the image at the thin-lens distance
%   1/(1/f - 1/sceneDistance) and rebuilds the wavefront from the oi focal
%   length and f-number.  A pinhole has no lens: the image is always at L,
%   and the magnification is set only by angles.  So we
%     * set the wvf focal length to L and the f-number to L/D, and
%     * set the ISETCam scene distance to a very large value, so the
%       thin-lens image distance equals L.
%   The physical object distance dObj enters only through the defocus
%   term (1/L + 1/dObj diopters), which is where the pinhole physics is.
%
%   A warning is issued if the image is too small to sample the pinhole
%   well (fewer than 32 samples across D in the pupil plane) or to hold
%   the blur.
%
%   See also pinhole.createWvf, pinhole.makeScene, oiCompute.

arguments
    scene (1,1) struct
    D     (1,1) double {mustBePositive}
    L     (1,1) double {mustBePositive}
    dObj  (1,1) double {mustBePositive}
    opts.Shape (1,1) string = "circle"
end

if opts.Shape ~= "circle"
    pinhole.aperture(opts.Shape);   % errors for an unknown shape
    error('pinhole:renderScene:shape', ...
        'Rendering supports only the circular pinhole so far (got "%s").', opts.Shape);
end

farAway = 1e6;   % m; makes the thin-lens image distance equal L
scene   = sceneSet(scene, 'distance', farAway);
waveNM  = sceneGet(scene, 'wave');

% Sampling check, using the oi size oiCompute will use (1/8 padding per side)
notes  = strings(0, 1);
fov    = sceneGet(scene, 'fov');
width  = 2 * L * tand(fov/2) * 1.25;
pupilN = D * width / (max(waveNM)*1e-9 * L);
t      = pinhole.theory(D, L, dObj, max(waveNM));
if pupilN < 32
    notes(end+1) = sprintf( ...
        'Only %.0f samples across the pinhole; widen the scene field of view.', pupilN);
    warning('pinhole:renderScene:pupilSampling', '%s', notes(end));
end
if width < 2 * max(t.geomBlur, t.airyDiam)
    notes(end+1) = sprintf('Image (%.2f mm) is not much larger than the blur (%.2f mm).', ...
        width*1e3, max(t.geomBlur, t.airyDiam)*1e3);
    warning('pinhole:renderScene:window', '%s', notes(end));
end

wvf = pinhole.createWvf(D, L, dObj, waveNM, Compute=false);
oi  = oiCompute(wvf, scene, 'pad value', 'mean', 'crop', true);
oi  = oiSet(oi, 'name', sprintf('D = %.0f um, dObj = %g m', D*1e6, dObj));
end
