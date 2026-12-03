function out = psfCase(p)
%PSFCASE One pinhole configuration: PSF, MTF, sharpness metrics and theory.
%
%   out = pinhole.api.psfCase(p)
%
%   Input struct p (SI units; validated again by pinhole.createWvf)
%     D, L, dObj   - Pinhole diameter, pinhole-to-image distance, object
%                    distance (m); dObj may be Inf
%     source       - "mono", "EE", "tungsten" or "D65" (pinhole.api.light)
%     waveNM       - Wavelength (nm) for "mono"
%     shape        - Pinhole shape (pinhole.aperture("list"))
%     nPixels      - Grid samples per side
%     pupilSamples - Minimum samples across the pinhole
%
%   Output struct out
%     metrics  - pinhole.psfMetrics: mtf50 (cyc/mm), ee50 (m), peakNorm
%                (1/m^2), peakGain, axialGain (dimensionless)
%     theory   - pinhole.theory at the theory wavelength (lengths in m)
%     theoryWaveNM, waves
%     psf      - Display image of the PSF: image (normalized to peak 1),
%                x (m, same axis for rows and columns).  Box-averaged to
%                at most about 201 samples per side, cropped to +/-1.5x the
%                larger of the geometric blur and the Airy diameter.
%     mtf      - Radially averaged MTF: freq (cyc/mm), values, up to
%                1.2x the diffraction cutoff D/(lambda_min*L)
%     sampling - dx (m), pupilSamples, nPixels, defocusDiopters
%
%   See also pinhole.createWvf, pinhole.psfMetrics, pinhole.theory.

arguments
    p (1,1) struct
end

[waves, thWave] = pinhole.api.light(p.source, p.waveNM);
[wvf, info] = pinhole.createWvf(p.D, p.L, p.dObj, waves, ...
    NPixels=p.nPixels, PupilSamples=p.pupilSamples, Shape=p.shape);

if string(p.source) == "mono"
    psf = wvfGet(wvf, 'psf', p.waveNM);
else
    psf = pinhole.broadbandPSF(wvf, char(p.source));
end
psf = max(psf, 0);

m = pinhole.psfMetrics(psf, info.dx, p.D);
out.metrics = rmfield(m, {'freq', 'mtf'});
out.theory  = pinhole.theory(p.D, p.L, p.dObj, thWave);
out.theoryWaveNM = thWave;
out.waves   = waves;

% --- PSF display image ----------------------------------------------------
tMax = pinhole.theory(p.D, p.L, p.dObj, max(waves));
n    = size(psf, 1);
c    = floor(n/2) + 1;
half = 1.5 * max(tMax.geomBlur, tMax.airyDiam);
h    = min([ceil(half / info.dx), c - 1, n - c]);  % half-width in samples
f    = max(1, ceil((2*h + 1) / 201));              % box-average factor
if f > 1
    psf = conv2(psf, ones(f) / f^2, 'same');
end
k = (-floor(h/f):floor(h/f)) * f;
img = psf(c + k, c + k);
out.psf.image = img / max(img(:));
out.psf.x     = k * info.dx;

% --- MTF -------------------------------------------------------------------
cutoff = p.D / (min(waves)*1e-9 * p.L) * 1e-3;     % cyc/mm
keep   = m.freq <= 1.2 * cutoff;
out.mtf.freq   = m.freq(keep)';
out.mtf.values = m.mtf(keep)';

out.sampling.dx              = info.dx;
out.sampling.pupilSamples    = info.pupilSamples;
out.sampling.nPixels         = p.nPixels;
out.sampling.defocusDiopters = info.defocusDiopters;
end
