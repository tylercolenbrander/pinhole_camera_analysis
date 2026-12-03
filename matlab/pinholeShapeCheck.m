function ap = pinholeShapeCheck(file)
%PINHOLESHAPECHECK Check a pinhole shape image against the rules and describe it.
%
%   ap = pinholeShapeCheck(file)
%
%   Run by `make shape-check SHAPE_FILE=shapes/my-shape.png`.  Reads the
%   image the way the Explorer and make figures do (pinhole.aperture), so a
%   file that passes here is accepted there.  Prints the open area, the
%   narrowest opening, and the "Samples across pinhole" it needs.  Stops
%   with a message saying what to fix when a rule is broken.
%
%   Input
%     file - Path to the image; relative paths are taken from the
%            repository folder
%
%   Output
%     ap   - The pinhole.aperture struct
%
%   Errors: pinholeShapeCheck:file, :fileType, and pinhole:aperture:* (the
%   drawing breaks a rule).
%
%   See also pinhole.aperture, pinholeShapeTemplate, pinholeParameters.

arguments
    file (1,1) string
end

repoDir = fileparts(fileparts(mfilename('fullpath')));
if ~isfile(file)
    file = string(fullfile(repoDir, file));
end
if ~isfile(file)
    error('pinholeShapeCheck:file', 'Shape file not found: %s', file);
end
lim = pinhole.api.init().limits;
[~, name, ext] = fileparts(file);
if ~ismember(lower(erase(ext, ".")), lim.ShapeFileExtensions)
    error('pinholeShapeCheck:fileType', ...
        '"%s" is not a supported type. Use .%s (save it as a black-and-white PNG).', ...
        ext, strjoin(lim.ShapeFileExtensions, ", ."));
end

ap = pinhole.aperture("mask-file", File=file);
n = size(ap.mask, 1);
needed = ceil(lim.MinOpeningSamples / ap.minWidthFraction);

fprintf('\n%s%s: OK\n', name, ext);
fprintf('  Size                 %d x %d pixels (the width is the pinhole size D)\n', n, n);
fprintf('  Open area            %.1f%% of the D x D square\n', 100 * ap.openFraction);
fprintf('  Equal-area diameter  %.3f D\n', sqrt(4 * ap.openFraction / pi));
fprintf('  Narrowest opening    %.3f D (%.0f pixels)\n', ap.minWidthFraction, ...
    ap.minWidthFraction * n);
if needed <= lim.PupilSamples(2)
    fprintf('  Samples across pinhole: at least %d (the default 128 %s)\n', ...
        max(needed, lim.PupilSamples(1)), okText(needed <= 128));
else
    fprintf(['  Too narrow to model: the narrowest opening would need %d samples ' ...
        'across the pinhole (at most %d).\n'], needed, lim.PupilSamples(2));
end
fprintf(['  Drawn as seen from behind the pinhole, looking out at the scene; ' ...
    'the blur of a point is this shape turned 180 degrees.\n\n']);
end

function text = okText(ok)
%OKTEXT "is enough" or "is not enough".
if ok
    text = "is enough";
else
    text = "is not enough; raise it in the Explorer or pinholeParameters.m";
end
end
