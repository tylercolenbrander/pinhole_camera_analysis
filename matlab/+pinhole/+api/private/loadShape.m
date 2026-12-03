function ap = loadShape(shape, shapeFile, pupilSamples)
%LOADSHAPE Check a shape choice and build it with pinhole.aperture.
%
%   ap = loadShape(shape, shapeFile, pupilSamples)
%
%   Shared by the pinhole.api functions.  The shape must be one of
%   pinhole.aperture("list"); "mask-file" needs a ShapeFile (already
%   checked by mustBeMaskFile).  The narrowest opening must span at least
%   limits().MinOpeningSamples pupil samples at the requested
%   PupilSamples, or the PSF of that opening is not resolved.
%
%   Inputs
%     shape        - Shape name (string)
%     shapeFile    - Path for "mask-file", else "" (string)
%     pupilSamples - Samples across the whole pinhole (D)
%
%   Output
%     ap - The pinhole.aperture struct
%
%   Errors: pinhole:api:invalidChoice, :invalidInput, :shapeSampling, and
%   pinhole:aperture:* for a drawing that breaks the shape-file rules.
%
%   See also pinhole.aperture, limits, mustBeMaskFile.

lim = limits();
mustBeChoice(shape, pinhole.aperture("list"), "Shape");
if shape == "mask-file" && shapeFile == ""
    error('pinhole:api:invalidInput', ...
        'Choose a shape file (ShapeFile) for the "mask-file" shape.');
end
ap = pinhole.aperture(shape, File=shapeFile);

samples = ap.minWidthFraction * pupilSamples;
if samples < lim.MinOpeningSamples
    needed = ceil(lim.MinOpeningSamples / ap.minWidthFraction);
    if needed <= lim.PupilSamples(2)
        advice = sprintf('Raise PupilSamples (samples across pinhole) to at least %d.', needed);
    else
        advice = sprintf(['That needs more than %d samples across the pinhole; make the ' ...
            'narrowest opening at least %.1f%% of the shape''s width.'], ...
            lim.PupilSamples(2), 100 * lim.MinOpeningSamples / lim.PupilSamples(2));
    end
    error('pinhole:api:shapeSampling', ...
        'The narrowest opening of the shape is only %.1f samples wide (at least %d needed). %s', ...
        samples, lim.MinOpeningSamples, advice);
end
end
