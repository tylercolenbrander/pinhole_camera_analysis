function mustBeWithin(value, name)
%MUSTBEWITHIN Validate a pinhole.api input against its range in limits().
%
%   mustBeWithin(value, name)
%
%   For use in arguments blocks.  Throws pinhole:api:outOfRange, with a
%   message naming the input and its allowed range, when value is not
%   finite and inside limits().(name).  ObjectDistance_m also accepts Inf
%   (an object at infinity).
%
%   Inputs
%     value - Numeric scalar to check
%     name  - Field of limits(), which is also the input's name
%
%   See also limits, mustBeChoice.

lim = limits();
range = lim.(name);
if name == "ObjectDistance_m" && isequal(value, Inf)
    return
end
if ~(isfinite(value) && value >= range(1) && value <= range(2))
    extra = "";
    if name == "ObjectDistance_m"
        extra = ", or Inf for an object at infinity";
    end
    error('pinhole:api:outOfRange', '%s must be between %g and %g%s (got %g).', ...
        name, range(1), range(2), extra, value);
end
end
