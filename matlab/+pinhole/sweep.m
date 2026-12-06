function res = sweep(D, L, dObj, opts)
%SWEEP Sharpness metrics over pinhole diameter, object distance and wavelength.
%
%   res = pinhole.sweep(D, L, dObj, Name=Value)
%
%   For every (diameter, object distance) pair one multi-wavelength wvf is
%   computed (pinhole.createWvf).  Metrics are measured on the
%   monochromatic PSFs at MonoWaves and on broadband (luminance-weighted)
%   PSFs for each source spectrum in Sources.
%
%   Inputs
%     D    - Pinhole diameters (m), increasing vector
%     L    - Pinhole-to-image distance (m), scalar
%     dObj - Object distances (m), vector; Inf allowed
%
%   Name-Value options
%     Waves     - Wavelengths in the wvf (nm). Default 400:25:700.  Used for
%                 the broadband PSFs and must include MonoWaves.
%     MonoWaves - Wavelengths reported individually (nm). Default [450 550 650].
%     Sources   - Broadband spectra for pinhole.broadbandPSF. Default
%                 {'EE','tungsten'}; {} skips the broadband calculation.
%     Shape     - Pinhole shape, one of pinhole.aperture("list") ("circle").
%                 D is the diameter of the circle enclosing the shape.
%     ShapeFile - The image for Shape "mask-file"
%     NPixels, PupilSamples, MediumIndex - Passed to pinhole.createWvf
%     Verbose   - Print progress (true)
%
%   Output struct res
%     .D, .L, .dObj, .monoWaves, .sources, .shape, .mediumIndex - the inputs
%     .shapeFile, .openFraction                  - the mask file ("" for a
%                                                  built-in shape), open area / D^2
%     .mono.<metric>(iD, iObj, iWave)            - monochromatic metrics
%     .broad.<metric>(iD, iObj, iSource)         - broadband metrics
%     .best.mono.<metric>(iObj, iWave)           - best diameter (m)
%     .best.broad.<metric>(iObj, iSource)        - best diameter (m)
%   <metric> is one of mtf50, mtf50x, mtf50y, ee50, peakGain, axialGain.  The best
%   diameters are computed by pinhole.findBest.
%
%   See also pinhole.createWvf, pinhole.psfMetrics, pinhole.findBest.

arguments
    D    (1,:) double {mustBePositive}
    L    (1,1) double {mustBePositive}
    dObj (1,:) double {mustBePositive}
    opts.Waves     (1,:) double {mustBePositive} = 400:25:700
    opts.MonoWaves (1,:) double {mustBePositive} = [450 550 650]
    opts.Sources   cell = {'EE', 'tungsten'}
    opts.NPixels      (1,1) double = 1024
    opts.PupilSamples (1,1) double = 128
    opts.Shape     (1,1) string = "circle"
    opts.ShapeFile (1,1) string = ""
    opts.Verbose   (1,1) logical = true
    opts.MediumIndex (1,1) double {mustBeGreaterThanOrEqual(opts.MediumIndex, 1)} = 1
end

if ~all(ismember(opts.MonoWaves, opts.Waves))
    error('pinhole:sweep:monoWaves', 'MonoWaves must be a subset of Waves.');
end

metrics = ["mtf50", "mtf50x", "mtf50y", "ee50", "peakGain", "axialGain"];
ap = pinhole.aperture(opts.Shape, File=opts.ShapeFile);   % read a mask file once

nD = numel(D); nO = numel(dObj);
nW = numel(opts.MonoWaves); nS = numel(opts.Sources);
for k = 1:numel(metrics)
    res.mono.(metrics(k))  = nan(nD, nO, nW);
    res.broad.(metrics(k)) = nan(nD, nO, nS);
end

tStart = tic;
for iO = 1:nO
    for iD = 1:nD
        [wvf, info] = pinhole.createWvf(D(iD), L, dObj(iO), opts.Waves, ...
            NPixels=opts.NPixels, PupilSamples=opts.PupilSamples, Aperture=ap, ...
            MediumIndex=opts.MediumIndex);
        area = {'OpenArea', info.openArea};

        for iW = 1:nW
            m = pinhole.psfMetrics(wvfGet(wvf, 'psf', opts.MonoWaves(iW)), info.dx, D(iD), area{:});
            for k = 1:numel(metrics)
                res.mono.(metrics(k))(iD, iO, iW) = m.(metrics(k));
            end
        end

        for iS = 1:nS
            psf = pinhole.broadbandPSF(wvf, opts.Sources{iS});
            m = pinhole.psfMetrics(psf, info.dx, D(iD), area{:});
            for k = 1:numel(metrics)
                res.broad.(metrics(k))(iD, iO, iS) = m.(metrics(k));
            end
        end
    end
    if opts.Verbose
        fprintf('dObj = %6.3g m done (%.0f s elapsed)\n', dObj(iO), toc(tStart));
    end
end

res.D = D; res.L = L; res.dObj = dObj;
res.waves = opts.Waves; res.monoWaves = opts.MonoWaves; res.sources = opts.Sources;
res.metrics = metrics;
res.npixels = opts.NPixels; res.pupilSamples = opts.PupilSamples; res.shape = opts.Shape;
res.shapeFile = opts.ShapeFile; res.openFraction = ap.openFraction;
res.mediumIndex = opts.MediumIndex;
res = pinhole.findBest(res);
end
