function mustBeImageFile(file)
%MUSTBEIMAGEFILE Validate a user's image file for pinhole.api.renderCase.
%
%   mustBeImageFile(file)
%
%   For use in arguments blocks.  An empty file ("") passes: renderCase
%   decides whether a file is needed.  Otherwise the file must exist, have
%   an extension in limits().ImageFileExtensions, be readable by imread,
%   and not be CMYK.  Messages suggest exporting the image as JPEG or PNG.
%
%   Inputs
%     file - Path to the image file (string scalar)
%
%   Errors
%     pinhole:api:fileNotFound    - no such file
%     pinhole:api:unsupportedFile - extension not allowed (HEIC, RAW, SVG,
%                                   ...), or a CMYK (print) image
%     pinhole:api:unreadableImage - the file is not a valid image
%
%   See also limits, imfinfo, pinhole.api.renderCase.

if file == ""
    return
end
lim = limits();
exportHint = "Export it as JPEG or PNG and choose that file.";
if ~isfile(file)
    error('pinhole:api:fileNotFound', 'ImageFile not found: %s', file);
end
[~, ~, ext] = fileparts(file);
if ~ismember(lower(erase(ext, ".")), lim.ImageFileExtensions)
    error('pinhole:api:unsupportedFile', ...
        'ImageFile type "%s" is not supported. Supported: .%s. %s', ...
        ext, strjoin(lim.ImageFileExtensions, ", ."), exportHint);
end
try
    info = imfinfo(file);
catch err
    error('pinhole:api:unreadableImage', ...
        'ImageFile could not be read as an image (%s). %s', err.message, exportHint);
end
if any(strcmpi({info.ColorType}, 'CMYK'))
    error('pinhole:api:unsupportedFile', ...
        'ImageFile is a CMYK (print) image, which is not supported. %s', exportHint);
end
end
