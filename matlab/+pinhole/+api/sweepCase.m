function out = sweepCase(p)
%SWEEPCASE Sharpness metrics over a range of pinhole diameters.
%
%   out = pinhole.api.sweepCase(p)
%
%   Input struct p (SI units)
%     D            - Pinhole diameters (m), increasing row vector
%     L, dObj      - Pinhole-to-image and object distance (m); dObj may be Inf
%     source, waveNM, shape, nPixels, pupilSamples - as in pinhole.api.psfCase
%
%   Output struct out
%     D                        - The diameters (m)
%     mtf50, ee50, peakGain, axialGain - Metric at each D (row vectors)
%     best                     - Best D (m) per metric, by the rules of
%                                pinhole.findBest; NaN if the optimum is at
%                                the edge of the range
%     theory                   - pinhole.theory at the theory wavelength
%                                (crossoverD, rayleighD, peakGainD, ... in m)
%     theoryWaveNM
%
%   See also pinhole.sweep, pinhole.findBest, pinhole.api.psfCase.

arguments
    p (1,1) struct
end

[waves, thWave] = pinhole.api.light(p.source, p.waveNM);
common = {'NPixels', p.nPixels, 'PupilSamples', p.pupilSamples, ...
    'Shape', string(p.shape), 'Verbose', false};

if string(p.source) == "mono"
    res = pinhole.sweep(p.D, p.L, p.dObj, 'Waves', waves, 'MonoWaves', waves, ...
        'Sources', {}, common{:});
    vals = res.mono;  best = res.best.mono;
else
    res = pinhole.sweep(p.D, p.L, p.dObj, 'Waves', waves, 'MonoWaves', 550, ...
        'Sources', {char(p.source)}, common{:});
    vals = res.broad; best = res.best.broad;
end

out.D = res.D;
for k = res.metrics
    out.(k)      = reshape(vals.(k), 1, []);
    out.best.(k) = best.(k);
end
out.theory = pinhole.theory(1, p.L, p.dObj, thWave);   % D-independent values
out.theory = rmfield(out.theory, {'geomBlur', 'airyDiam', 'fresnelNum'});
out.theoryWaveNM = thWave;
end
