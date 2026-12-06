function tests = test_pinhole
%TEST_PINHOLE Unit tests for the +pinhole package.
%
%   Run with:  startup_pinhole; results = runtests('test_pinhole')
%
%   The tests check the wavefront pinhole model against closed-form
%   limits: Airy (small pinhole), geometric shadow (large pinhole), and
%   the exact paraxial Fresnel on-axis irradiance (any pinhole).
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.L    = 0.05;    % 50 mm pinhole-to-image distance
tc.TestData.wave = 550;     % nm
end

%% Closed-form theory

function testCrossoverEqualizesBlur(tc)
L = tc.TestData.L;
for dObj = [0.1 1 Inf]
    t  = pinhole.theory(1e-4, L, dObj, 550);
    tc2 = pinhole.theory(t.crossoverD, L, dObj, 550);
    tc.verifyEqual(tc2.geomBlur, tc2.airyDiam, 'RelTol', 1e-12);
end
end

function testCrossoverAtInfinityIs156(tc)
L = tc.TestData.L; lambda = 550e-9;
t = pinhole.theory(1e-4, L, Inf, 550);
tc.verifyEqual(t.crossoverD / sqrt(lambda*L), sqrt(2.44), 'RelTol', 1e-12);
tc.verifyEqual(t.rayleighD  / sqrt(lambda*L), 1.9,        'RelTol', 1e-12);
end

%% Water (a medium of refractive index n)

function testTheoryInWaterUsesWavelengthInMedium(tc)
% In a medium of index n the wavelength is lambda/n: the Airy diameter
% shrinks by n, every sqrt(lambda L) diameter by sqrt(n); the geometric
% blur does not change.
L = tc.TestData.L; n = 1.34;
air   = pinhole.theory(2e-4, L, 1, 550);
water = pinhole.theory(2e-4, L, 1, 550, MediumIndex=n);
tc.verifyEqual(water.airyDiam,   air.airyDiam / n,         'RelTol', 1e-12);
tc.verifyEqual(water.rayleighD,  air.rayleighD / sqrt(n),  'RelTol', 1e-12);
tc.verifyEqual(water.crossoverD, air.crossoverD / sqrt(n), 'RelTol', 1e-12);
tc.verifyEqual(water.peakGainD,  air.peakGainD / sqrt(n),  'RelTol', 1e-12);
tc.verifyEqual(water.geomBlur,   air.geomBlur,             'RelTol', 1e-12);
tc.verifyEqual(water.fresnelNum, air.fresnelNum * n,       'RelTol', 1e-12);
end

function testAiryLimitInWater(tc)
% The wavefront model in water: the Airy EE50 at wavelength lambda/n, on
% the real image plane (meters).
L = tc.TestData.L; D = 30e-6; n = 1.34; lambdaWater = 550e-9 / n;
[wvf, info] = pinhole.createWvf(D, L, Inf, 550, MediumIndex=n);
m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, D);
v50 = fzero(@(v) 0.5 - besselj(0,v)^2 - besselj(1,v)^2, 1.6);
tc.verifyEqual(m.ee50, 2 * v50 * lambdaWater * L / (pi * D), 'RelTol', 0.03);
end

%% Wavefront model limits

function testAiryLimit(tc)
% Tiny Fresnel number: PSF is the Airy pattern.
L = tc.TestData.L; D = 30e-6; lambda = 550e-9;
[wvf, info] = pinhole.createWvf(D, L, Inf, 550);
psf = wvfGet(wvf, 'psf');
m = pinhole.psfMetrics(psf, info.dx, D);
% Airy encircled energy is EE(v) = 1 - J0(v)^2 - J1(v)^2 with
% v = pi*D*r/(lambda*L).  Solve EE(v) = 0.5 (v is about 1.68).
v50 = fzero(@(v) 0.5 - besselj(0,v)^2 - besselj(1,v)^2, 1.6);
ee50Airy = 2 * v50 * lambda * L / (pi * D);
tc.verifyEqual(m.ee50, ee50Airy, 'RelTol', 0.03);
end

function testGeometricLimit(tc)
% Large Fresnel number: PSF approaches the uniform shadow of the pinhole.
L = tc.TestData.L; D = 1.5e-3; dObj = 0.1;
[wvf, info] = pinhole.createWvf(D, L, dObj, 550);
m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, D);
t = pinhole.theory(D, L, dObj, 550);
% 50% of a uniform disk of diameter B lies within diameter B/sqrt(2)
tc.verifyEqual(m.ee50, t.geomBlur / sqrt(2), 'RelTol', 0.05);
end

function testFresnelOnAxisIrradiance(tc)
% Exact paraxial result: I0/Iinc = (Leff/L)^2 * 4 sin^2(pi a^2/(2 lambda Leff))
% Diameters are kept away from the Fresnel zeros (about two zones open),
% where the on-axis value is extremely sensitive to how the pinhole edge
% is sampled. The on-axis error falls as ~1/PupilSamples (8.7% at 64,
% 0.4% at 512 for D = 380 um, dObj = 0.25 m), so we use 512 here.
L = tc.TestData.L; lambda = 550e-9;
for dObj = [0.25 Inf]
    for D = [0.15 0.3 0.38] * 1e-3
        [wvf, info] = pinhole.createWvf(D, L, dObj, 550, ...
            PupilSamples=512, NPixels=2048);
        m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, D);
        t = pinhole.theory(D, L, dObj, 550);
        expected = (t.Leff/L)^2 * 4 * sin(pi*(D/2)^2 / (2*lambda*t.Leff))^2;
        tc.verifyEqual(m.axialGain, expected, 'RelTol', 0.03, ...
            sprintf('D = %.0f um, dObj = %g m', D*1e6, dObj));
    end
end
end

function testCommonGridAcrossWavelengths(tc)
L = tc.TestData.L; D = 0.3e-3;
[wvf, info] = pinhole.createWvf(D, L, 1, [450 550 650]);
for w = [450 550 650]
    x = wvfGet(wvf, 'psf support', 'm', w);
    tc.verifyEqual(x(2) - x(1), info.dx, 'RelTol', 1e-3);
end
end

function testGridConvergence(tc)
% Doubling the grid size should not change the metrics materially.
L = tc.TestData.L; D = 0.3e-3;
[w1, i1] = pinhole.createWvf(D, L, 0.5, 550);
[w2, i2] = pinhole.createWvf(D, L, 0.5, 550, NPixels=2048, PupilSamples=256);
m1 = pinhole.psfMetrics(wvfGet(w1, 'psf'), i1.dx, D);
m2 = pinhole.psfMetrics(wvfGet(w2, 'psf'), i2.dx, D);
tc.verifyEqual(m1.mtf50, m2.mtf50, 'RelTol', 0.02);
tc.verifyEqual(m1.ee50,  m2.ee50,  'RelTol', 0.02);
end

%% Extension points

function testCircleShapeIsDefaultPupil(tc)
% Shape="circle" must reproduce the original (no aperture mask) result.
L = tc.TestData.L; D = 0.25e-3;
w1 = pinhole.createWvf(D, L, 1, 550);
w2 = pinhole.createWvf(D, L, 1, 550, Shape="circle");
tc.verifyEqual(wvfGet(w2, 'psf'), wvfGet(w1, 'psf'));
tc.verifyError(@() pinhole.aperture("triangle"), 'pinhole:aperture:unknownShape');
tc.verifyError(@() pinhole.makeScene("nope", 10), 'pinhole:makeScene:unknownScene');
end

function testWvfGridGuardForCircle(tc)
% A circular pinhole too large for the grid is refused, as other shapes are,
% instead of being cut off by the grid edge.
tc.verifyError(@() pinhole.createWvf(2e-3, 8.7e-3, Inf, 465, NPixels=512, Compute=false), ...
    'pinhole:createWvf:grid');
end

function testImageFileSceneGrayAndIndexed(tc)
% A grayscale PNG keeps its aspect ratio at the requested rows; an
% indexed GIF is read through its color map (red stays red).
folder = scratchFolder(tc);
grayFile = fullfile(folder, 'ramp.png');
imwrite(uint8(repmat(0:255, 64, 1)), grayFile);                 % 64 x 256
[scene, info] = pinhole.makeScene("image-file", 10, ImageFile=grayFile, Rows=128);
tc.verifyEqual(sceneGet(scene, 'rows'), 128);
tc.verifyEqual(sceneGet(scene, 'cols'), 512);
tc.verifyEqual(sceneGet(scene, 'fov'), 10, 'RelTol', 1e-9);
tc.verifySubstring(string(info.description), "ramp.png");

gifFile = fullfile(folder, 'stripes.gif');
imwrite(uint8(kron(0:3, ones(32, 16))), [0 0 0; 1 0 0; 0 1 0; 0 0 1], gifFile);
scene = pinhole.makeScene("image-file", 10, ImageFile=gifFile, Rows=128);
rgb = sceneGet(scene, 'rgb');
tc.verifyGreaterThan(max(rgb(:, :, 1) - rgb(:, :, 2), [], 'all'), 0.3);
tc.verifyError(@() pinhole.makeScene("image-file", 10), 'pinhole:makeScene:imageFile');
end

%% Metrics helpers

function testBestDiameterParabola(tc)
D = logspace(-4, -3, 21);
v = -(log(D) - log(3e-4)).^2;          % peak exactly at 0.3 mm
tc.verifyEqual(pinhole.bestDiameter(D, v, 'max'), 3e-4, 'RelTol', 1e-6);
tc.verifyTrue(isnan(pinhole.bestDiameter(D, D, 'max')));   % edge => NaN
end

%% Photon noise (pinhole.photonLimit, pinhole.depthRadiance, pinhole.nautilus)

function testPhotonLimitHandCalculation(tc)
% Photons per receptor N = R * A * (pi d^2/4)/L^2 * dt * eta.  The finest
% detectable grating is where MTF_optics * MTF_receptor = k/(C sqrt(N)).
% Synthetic optics MTF 1 - f/fc; receptor MTF 2 J1(pi d f)/(pi d f).
fc = 1e5;                                   % cycles/m on the image plane
f = 0:100:2*fc;  mtf = max(0, 1 - f/fc);
A = pi*(1e-3)^2/4; L = 8.7e-3; d = 5e-6; dt = 0.05; eta = 0.4; R = 1e18;   % N about 4000
C = 0.5; k = 2;
p = pinhole.photonLimit(f, mtf, A, L, R, ReceptorDiameter=d, ...
    IntegrationTime=dt, Efficiency=eta, Contrast=C, Threshold=k);
N = R * A * (pi*d^2/4) / L^2 * dt * eta;
tc.verifyEqual(p.photons, N, 'RelTol', 1e-12);
T = k / (C*sqrt(N));
tc.verifyEqual(p.threshold, T, 'RelTol', 1e-12);
jinc = @(x) 2*besselj(1, x)./x;
fStar = fzero(@(x) (1 - x/fc) .* jinc(pi*d*x) - T, [1 fc]);
tc.verifyEqual(p.cutoff, fStar, 'RelTol', 1e-3);                 % cycles/m
tc.verifyEqual(p.cutoffPerDegree, fStar * L * pi/180, 'RelTol', 1e-3);
end

function testPupilMtfDiffractionLimit(tc)
% A small pinhole far from the image (D^2/(lambda L) << 1): the MTF is the
% diffraction MTF of a circle, (2/pi)(acos v - v sqrt(1 - v^2)),
% v = lambda L f / D, zero from the cutoff D/(lambda L) on.
D = 20e-6; L = 1; lam = 500e-9;
m = pinhole.pupilMTF(pinhole.aperture("circle").mask, D, L, Inf, 500, NAngles=1);
v = min(m.freq * lam * L / D, 1);
expected = (2/pi) * (acos(v) - v .* sqrt(1 - v.^2));
tc.verifyEqual(m.mtf, expected, 'AbsTol', 0.01);
tc.verifyEqual(m.freq(end), D / (lam*L), 'RelTol', 1e-9);
end

function testPupilMtfGeometricLimit(tc)
% A large pinhole close to the image, in water (D^2/(lambda L) about 2600,
% far beyond a wavefront grid): the MTF is that of the shadow, a disk of
% diameter D (1 + L/dObj): |2 J1(pi B f)/(pi B f)|.
D = 2.8e-3; L = 8.7e-3;
jinc = @(x) abs(2*besselj(1, x)./x);
for dObj = [Inf L]
    B = D * (1 + L/dObj);
    m = pinhole.pupilMTF(pinhole.aperture("circle").mask, D, L, dObj, 465, ...
        MediumIndex=1.34, NAngles=1);
    keep = m.freq > 0 & m.freq * B < 3;
    tc.verifyGreaterThan(m.freq(end) * B, 3, "frequencies reach past the third zero");
    tc.verifyEqual(m.mtf(keep), jinc(pi * B * m.freq(keep)), 'AbsTol', 0.01);
end
end

function testPupilMtfMatchesWavefront(tc)
% Where the wavefront grid holds the pinhole, the two calculations agree:
% the MTF along x and along y from createWvf + psfMetrics, for a circle and
% an oval, in water.  (The axes, not psfMetrics' ring average: its first
% rings mix frequencies up to 1.4 times their label.)
L = 8.7e-3;
for shape = ["circle" "oval"]
    ap = pinhole.aperture(shape);
    for D = [150e-6 400e-6]
        [wvf, info] = pinhole.createWvf(D, L, Inf, 465, MediumIndex=1.34, Aperture=ap);
        w = pinhole.psfMetrics(wvfGet(wvf, 'psf', 465), info.dx, D, OpenArea=info.openArea);
        m = pinhole.pupilMTF(ap.mask, D, L, Inf, 465, MediumIndex=1.34, NAngles=2);
        f = w.freq * 1e3;                            % cycles/m
        keep = f <= m.freq(end);
        label = sprintf('%s, D = %.0f um', shape, D*1e6);
        tc.verifyEqual(interp1(m.freq, m.mtfByAngle(:, 1), f(keep)), w.mtfX(keep), ...
            'AbsTol', 0.02, label + " along x");
        tc.verifyEqual(interp1(m.freq, m.mtfByAngle(:, 2), f(keep)), w.mtfY(keep), ...
            'AbsTol', 0.02, label + " along y");
    end
end
end

function testPupilMtfWaterIsWavelengthInMedium(tc)
% In a medium of index n the MTF is the vacuum MTF at wavelength lambda/n.
mask = pinhole.aperture("oval").mask;
a = pinhole.pupilMTF(mask, 1e-3, 8.7e-3, 2, 465, MediumIndex=1.34);
b = pinhole.pupilMTF(mask, 1e-3, 8.7e-3, 2, 465/1.34);
tc.verifyEqual(a.freq, b.freq, 'RelTol', 1e-12);
tc.verifyEqual(a.mtf, b.mtf, 'AbsTol', 1e-12);
end

function testPhotonLimitStopsAtFirstNull(tc)
% Past the first null of the MTF the grating is seen with reversed
% contrast (spurious resolution).  In bright light, when the null does not
% quite reach the threshold, the cutoff is the null, not a later lobe.
f = linspace(0, 5e4, 2001);
B = 1e-4;                                       % a 100 um shadow
mtf = abs(2*besselj(1, pi*B*f) ./ (pi*B*f)) + 1e-3;   % nulls filled in a little
mtf(1) = 1;
p = pinhole.photonLimit(f, mtf, 1e-6, 0.01, 1e30, ReceptorDiameter=1e-7);
fNull = fzero(@(x) besselj(1, x), 3.8) / (pi*B);   % first zero of 2 J1(x)/x
tc.verifyLessThan(p.threshold, 1e-3, "the threshold is below the filled-in null");
tc.verifyEqual(p.cutoff, fNull, 'RelTol', 0.01);
end

function testPhotonLimitDarkAndVector(tc)
% Too few photons: nothing is detectable (cutoff 0).  Radiance may be a
% vector; more light never lowers the cutoff.
f = 0:100:2e5; mtf = max(0, 1 - f/1e5);
p = pinhole.photonLimit(f, mtf, 1e-6, 0.01, [1e6 1e14 1e16 1e18]);
tc.verifyEqual(p.cutoff(1), 0);
tc.verifyTrue(all(diff(p.cutoff) >= 0));
tc.verifySize(p.photons, [1 4]);
end

function testDepthRadianceFollowsBeerLambert(tc)
% lit(z) = lit0 - Kd z / ln(10): Kd = 0.025/m loses 1 lit every 92 m.
lit = pinhole.depthRadiance([0 100 500], 17.5, 0.025);
tc.verifyEqual(lit, 17.5 - 0.025*[0 100 500]/log(10), 'RelTol', 1e-12);
end

function testPigmentAbsorbancePeaksAtLambdaMax(tc)
% Govardovskii et al. 2000 alpha band: 1 at lambda_max, below half by
% 400 and 550 nm for a 465 nm pigment.
w = 300:0.1:800;
s = pinhole.pigmentAbsorbance(w, 465);
[m, i] = max(s);
tc.verifyEqual(w(i), 465, 'AbsTol', 1);
tc.verifyEqual(m, 1, 'AbsTol', 0.01);
tc.verifyLessThan(pinhole.pigmentAbsorbance([400 550], 465), 0.5);
end

function testPigmentBandwidthScalesWithLambdaMax(tc)
% The template is a function of lambda_max/lambda, so its width in nm is
% close to proportional to lambda_max; about 100 nm in the blue.
b465 = pinhole.pigmentBandwidth(465);
tc.verifyEqual(pinhole.pigmentBandwidth(500) / b465, 500/465, 'RelTol', 0.01);
tc.verifyGreaterThan(b465, 70);
tc.verifyLessThan(b465, 130);
end

function testLampLitEqualEnergyByHand(tc)
% An equal-energy lamp of luminance Lv has spectral radiance
% E = Lv/(683 lm/W * int V) W m^-2 sr^-1 nm^-1, int V = 106.86 nm (CIE
% 1924).  Its photon radiance is E lambda/(h c); lampLit averages that
% over the pigment's absorbance and takes log10 (lit).
Lv = 17;
[lit, info] = pinhole.lampLit(Lv, "equalEnergy", 465);
w = info.wave_nm;
A = pinhole.pigmentAbsorbance(w, 465);
q = Lv / (683 * 106.86) * (w * 1e-9) / (6.62607015e-34 * 2.99792458e8);
tc.verifyEqual(lit, log10(trapz(w, q .* A) / trapz(w, A)), 'AbsTol', 0.01);
tc.verifyEqual(pinhole.lampLit(10 * Lv, "equalEnergy", 465), lit + 1, 'AbsTol', 1e-9);
end

function testLampLitUnknownLampErrors(tc)
tc.verifyError(@() pinhole.lampLit(17, "noSuchLamp", 465), 'pinhole:lampLit:lamp');
end

function testNautilusValues(tc)
% Literature values (SI) and the efficiency built from them.
p = pinhole.nautilus();
tc.verifyEqual(p.imageDistance, 8.7e-3);                 % Muntz & Raj 1984
tc.verifyEqual(p.pupilRange, [0.4e-3 2.8e-3]);
tc.verifyEqual(p.wavelength, 465);                       % nm, Hara et al. 1995
tc.verifyEqual(p.efficiency, ...
    (1 - exp(-p.absorptionCoefficient * p.rhabdomLength)) * p.transduction, 'RelTol', 1e-12);
tc.verifyEqual(p.efficiency, 0.4174, 'AbsTol', 1e-3);
% Receptor: a circle of the area per receptor at 19767 per mm^2 (Muntz &
% Raj 1984, Table 1) is 8.03 um across.
tc.verifyEqual(p.receptorDiameter, 8.03e-6, 'AbsTol', 0.01e-6);
tc.verifyEqual(p.bandwidth, pinhole.pigmentBandwidth(465), 'RelTol', 1e-12);
tc.verifyEqual(p.typicalPupil, 1e-3);
% Every value says where it came from, as measured, calculated or estimate.
values = setdiff(string(fieldnames(p)).', ["basis" "estimated"], 'stable');
tc.verifyEqual(sort(string(fieldnames(p.basis)).'), sort(values));
kinds = extractBefore(string(struct2cell(p.basis)).', ":");
tc.verifyTrue(all(ismember(kinds, ["measured" "calculated" "estimate"])), ...
    "Each basis line starts with measured:, calculated: or estimate:");
tc.verifyEqual(sort(p.estimated), sort(["absorptionCoefficient" "transduction" ...
    "integrationTime" "surfaceLit" "attenuation" "drumLamp"]));
for f = p.estimated
    tc.verifyGreaterThan(strlength(p.basis.(f)), 60, ...
        "Estimate " + f + " should say how it was estimated");
end
end
