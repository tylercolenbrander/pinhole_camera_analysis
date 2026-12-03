function mustBeChoice(value, choices, name)
%MUSTBECHOICE Validate a pinhole.api input against a list of allowed values.
%
%   mustBeChoice(value, choices, name)
%
%   For use in arguments blocks.  Throws pinhole:api:invalidChoice, with a
%   message naming the input and listing the choices, when value is not
%   one of them.
%
%   Inputs
%     value   - Scalar string or number to check
%     choices - Allowed values (string or numeric array)
%     name    - The input's name, for the message
%
%   See also limits, mustBeWithin.

if ~any(choices == value)
    error('pinhole:api:invalidChoice', '%s must be one of: %s (got %s).', ...
        name, strjoin(string(choices), ", "), string(value));
end
end
