function [vals, best, res, thWave] = sweepMetrics(D, L, dObj, opts)
%SWEEPMETRICS Run pinhole.sweep for the chosen light and pick its results.
%
%   [vals, best, res, thWave] = sweepMetrics(D, L, dObj, opts)
%
%   Shared by pinhole.api.sweepCase and pinhole.api.bestVsDistanceCase.
%   Monochromatic light computes one wavelength; broadband light computes
%   the source spectrum and reports the luminance-weighted PSF metrics.
%   Works in SI, like pinhole.sweep.
%
%   Inputs
%     D    - Pinhole diameters (m), increasing
%     L    - Pinhole-to-image distance (m)
%     dObj - Object distances (m), Inf allowed
%     opts - Struct with Source, Wavelength_nm, Shape, ShapeFile, NPixels,
%            PupilSamples, MediumIndex (already validated by the caller)
%
%   Outputs
%     vals   - Metric arrays vals.<metric>(iD, iObj) (pinhole.sweep units)
%     best   - Best diameters best.<metric>(iObj) (m; NaN at a range edge)
%     res    - The whole pinhole.sweep result
%     thWave - Wavelength for the closed forms (nm), from pinhole.api.light
%
%   See also pinhole.sweep, pinhole.findBest, pinhole.api.light.

[waves, thWave] = pinhole.api.light(opts.Source, opts.Wavelength_nm);
common = {'NPixels', opts.NPixels, 'PupilSamples', opts.PupilSamples, ...
    'Shape', opts.Shape, 'ShapeFile', opts.ShapeFile, 'Verbose', false, ...
    'MediumIndex', opts.MediumIndex};
if opts.Source == "mono"
    res = pinhole.sweep(D, L, dObj, 'Waves', waves, 'MonoWaves', waves, ...
        'Sources', {}, common{:});
    vals = res.mono;  best = res.best.mono;
else
    res = pinhole.sweep(D, L, dObj, 'Waves', waves, 'MonoWaves', 550, ...
        'Sources', {char(opts.Source)}, common{:});
    vals = res.broad; best = res.best.broad;
end
end
