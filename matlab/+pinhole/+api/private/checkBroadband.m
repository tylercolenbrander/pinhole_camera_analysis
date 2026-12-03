function checkBroadband(source, nPixels, nDiameters)
%CHECKBROADBAND Limits that apply only to broadband light.
%
%   checkBroadband(source, nPixels)
%   checkBroadband(source, nPixels, nDiameters)
%
%   Broadband light computes 13 wavelengths, so it allows a smaller grid
%   and fewer sweep diameters (limits().BroadbandMaxPixels and
%   .BroadbandMaxDiameters).  Throws pinhole:api:invalidInput otherwise.
%
%   See also limits.

arguments
    source     (1,1) string
    nPixels    (1,1) double
    nDiameters (1,1) double = 0
end

if source == "mono"
    return
end
lim = limits();
if nPixels > lim.BroadbandMaxPixels
    error('pinhole:api:invalidInput', ...
        'Broadband light supports NPixels up to %d (13 wavelengths are held in memory).', ...
        lim.BroadbandMaxPixels);
end
if nDiameters > lim.BroadbandMaxDiameters
    error('pinhole:api:invalidInput', ...
        'Broadband sweeps support up to %d diameters (each costs 13 wavelengths).', ...
        lim.BroadbandMaxDiameters);
end
end
