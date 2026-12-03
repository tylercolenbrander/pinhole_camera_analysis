function mustBeMaskFile(file)
%MUSTBEMASKFILE Validate a pinhole shape file for the pinhole.api functions.
%
%   mustBeMaskFile(file)
%
%   For use in arguments blocks.  An empty file ("") passes: the caller
%   decides whether a file is needed.  Otherwise the file must exist, have
%   an extension in limits().ShapeFileExtensions (lossless formats only:
%   JPEG compression puts gray speckle on the edges), and be readable by
%   imread.  The drawing itself (square, size, inside the circle) is
%   checked by pinhole.aperture.
%
%   Inputs
%     file - Path to the shape image (string scalar)
%
%   Errors
%     pinhole:api:fileNotFound    - no such file
%     pinhole:api:unsupportedFile - extension not allowed
%     pinhole:api:unreadableImage - the file is not a valid image
%
%   See also limits, pinhole.aperture, mustBeImageFile.

if file == ""
    return
end
lim = limits();
hint = "Save the shape as a black-and-white PNG.";
if ~isfile(file)
    error('pinhole:api:fileNotFound', 'ShapeFile not found: %s', file);
end
[~, ~, ext] = fileparts(file);
if ~ismember(lower(erase(ext, ".")), lim.ShapeFileExtensions)
    error('pinhole:api:unsupportedFile', ...
        'ShapeFile type "%s" is not supported. Supported: .%s. %s', ...
        ext, strjoin(lim.ShapeFileExtensions, ", ."), hint);
end
try
    imfinfo(file);
catch err
    error('pinhole:api:unreadableImage', ...
        'ShapeFile could not be read as an image (%s). %s', err.message, hint);
end
end
