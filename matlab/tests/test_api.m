function tests = test_api
%TEST_API Tests for pinhole.api, the backend boundary the app calls.
%
%   Run with:  make test TEST_NAME='test_api/*'
%
%   Each pinhole.api function takes display units and returns display
%   units, with the unit in every name.  The expected values here are
%   computed in the test from closed forms, in display units, so a wrong
%   unit conversion in pinhole.api fails a test, as does a wrong result.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.TestData.L_mm   = 50;
tc.TestData.lambda = 550e-9;          % m, for the closed forms below
end

%% init and limits

function testInitReportsChoicesAndLimits(tc)
info = pinhole.api.init();
tc.verifyEqual(info.shapes, pinhole.aperture("list"));
tc.verifyEqual(info.shapeLabels, ["Circle" "Square" "Slit-vertical" "Bar-horizontal" ...
    "Crescent" "U-shape" "W-shape" "Two-pinholes" "Oval" "Mask-file"]);    % shown; same order
tc.verifyEqual(info.scenes, pinhole.makeScene("list"));
tc.verifyEqual(info.limits.Diameter_um, [5 5000]);
tc.verifyEqual(info.limits.Sources, ["mono" "EE" "tungsten" "D65"]);
tc.verifyEqual(info.matlabRelease, "R" + string(version('-release')));
end

%% psfCase

function testPsfCaseTheoryInDisplayUnits(tc)
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda;
out = pinhole.api.psfCase(Diameter_um=229);
t = out.theory;
tc.verifyEqual(t.crossover_um,      sqrt(2.44*lambda*L) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(t.rayleigh_um,       1.9*sqrt(lambda*L) * 1e6,  'RelTol', 1e-9);
tc.verifyEqual(t.oneFresnelZone_um, 2*sqrt(lambda*L) * 1e6,    'RelTol', 1e-9);
tc.verifyEqual(t.geometricBlur_um,  229, 'RelTol', 1e-9);          % object at infinity
tc.verifyEqual(t.airyDiameter_um,   2.44*lambda*L/229e-6 * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(t.effectiveDistance_mm, 50, 'RelTol', 1e-12);
tc.verifyEqual(t.wavelength_nm, 550);
tc.verifyEqual(out.wavelengths_nm, 550);
end

function testPsfCaseAiryEE50InMicrons(tc)
% D = 30 um: Airy pattern; EE50 diameter = 2*v50*lambda*L/(pi*D).
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda; D = 30e-6;
v50 = fzero(@(v) 0.5 - besselj(0,v)^2 - besselj(1,v)^2, 1.6);
out = pinhole.api.psfCase(Diameter_um=30);
tc.verifyEqual(out.metrics.ee50_um, 2*v50*lambda*L/(pi*D) * 1e6, 'RelTol', 0.03);
end

function testPsfCaseMatchesPackage(tc)
% Same numbers as calling the package directly (SI), converted for display.
out = pinhole.api.psfCase(Diameter_um=229);
[wvf, info] = pinhole.createWvf(229e-6, 0.05, Inf, 550);
m = pinhole.psfMetrics(wvfGet(wvf, 'psf'), info.dx, 229e-6);
tc.verifyEqual(out.metrics.mtf50_cyc_per_mm, m.mtf50,       'RelTol', 1e-12);
tc.verifyEqual(out.metrics.ee50_um,          m.ee50 * 1e6,  'RelTol', 1e-12);
tc.verifyEqual(out.metrics.peakNorm_per_mm2, m.peakNorm * 1e-6, 'RelTol', 1e-12);
tc.verifyEqual(out.sampling.dx_um,           info.dx * 1e6, 'RelTol', 1e-12);
end

function testPsfCaseDisplayAxes(tc)
% PSF image: peak 1, square, centered axis in um spanning about +/-1.5x the
% larger blur; MTF up to 1.2x the diffraction cutoff D/(lambda L) in cyc/mm.
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda;
out = pinhole.api.psfCase(Diameter_um=229);
tc.verifyEqual(max(out.psf.image(:)), 1, 'AbsTol', 1e-12);
tc.verifyEqual(numel(out.psf.x_um), size(out.psf.image, 1));
tc.verifyEqual(size(out.psf.image, 1), size(out.psf.image, 2));
half = 1.5 * max(out.theory.geometricBlur_um, out.theory.airyDiameter_um);
tc.verifyEqual(max(out.psf.x_um), half, 'RelTol', 0.05);
tc.verifyEqual(min(out.psf.x_um), -max(out.psf.x_um), 'AbsTol', 1e-9);
cutoff = 229e-6 / (lambda * L) * 1e-3;
tc.verifyLessThanOrEqual(max(out.mtf.freq_cyc_per_mm), 1.2 * cutoff);
tc.verifyGreaterThan(max(out.mtf.freq_cyc_per_mm), 1.1 * cutoff);
end

function testPsfCaseRejectsBadInput(tc)
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=2), 'pinhole:api:outOfRange');
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=229, ObjectDistance_m=0.001), ...
    'pinhole:api:outOfRange');
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=229, Wavelength_nm=900), ...
    'pinhole:api:outOfRange');
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=229, Source="laser"), ...
    'pinhole:api:invalidChoice');
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=229, NPixels=300), ...
    'pinhole:api:invalidChoice');
tc.verifyError(@() pinhole.api.psfCase(Diameter_um=229, Source="EE", NPixels=2048), ...
    'pinhole:api:invalidInput');
end

%% sweepCase

function testSweepCaseFindsHeadlineDiameter(tc)
% Published result (WORKLOG): best MTF50 diameter 229.1 um at L = 50 mm,
% 550 nm, object at infinity.
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda;
out = pinhole.api.sweepCase(DiameterMin_um=150, DiameterMax_um=350, NDiameters=11);
tc.verifyEqual(out.diameters_um([1 end]), [150 350], 'RelTol', 1e-12);
ratios = out.diameters_um(2:end) ./ out.diameters_um(1:end-1);
tc.verifyEqual(ratios, repmat(ratios(1), size(ratios)), 'RelTol', 1e-9);   % log-spaced
tc.verifyEqual(out.best.mtf50_um, 229.1, 'RelTol', 0.03);
tc.verifyEqual(out.crossover_um, sqrt(2.44*lambda*L) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(out.oneFresnelZone_um, 2*sqrt(lambda*L) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(out.theoryWavelength_nm, 550);
tc.verifySize(out.mtf50_cyc_per_mm, [1 11]);
tc.verifySize(out.ee50_um, [1 11]);
end

function testSweepCaseRejectsBadRange(tc)
tc.verifyError(@() pinhole.api.sweepCase(DiameterMin_um=300, DiameterMax_um=310), ...
    'pinhole:api:invalidInput');
tc.verifyError(@() pinhole.api.sweepCase(Source="EE", NDiameters=31), ...
    'pinhole:api:invalidInput');
end

%% bestVsDistanceCase

function testBestVsDistanceMatchesPublishedValues(tc)
% Published results (results/bestDiameters.csv, 550 nm, L = 50 mm): best
% MTF50 diameter 186.5 um at 0.1 m, 209.1 um at 0.25 m, 229.1 um at
% infinity.  Distances in m, vergence 1/d in 1/m, diameters in um.
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda;
out = pinhole.api.bestVsDistanceCase(ObjectDistanceMin_m=0.1, ObjectDistanceMax_m=0.25, ...
    NDistances=2, IncludeInfinity=true, DiameterMin_um=150, DiameterMax_um=300, NDiameters=9);
d = [0.1 0.25 Inf];
tc.verifyEqual(out.objectDistances_m, d);
tc.verifyEqual(out.vergence_per_m, [10 4 0], 'RelTol', 1e-12);
tc.verifyEqual(out.diameters_um([1 end]), [150 300], 'RelTol', 1e-12);
tc.verifyEqual(out.best.mtf50_um, [186.5 209.1 229.1], 'RelTol', 0.03);
tc.verifyEqual(out.crossover_um, sqrt(2.44*lambda*L ./ (1 + L./d)) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(out.oneFresnelZone_um, 2*sqrt(lambda ./ (1/L + 1./d)) * 1e6, 'RelTol', 1e-9);
tc.verifySize(out.mtf50_cyc_per_mm, [3 9]);
tc.verifySize(out.ee50_um, [3 9]);
tc.verifyEqual(out.bestAtEdge, false(1, 3));
tc.verifyEqual(out.message, "");
tc.verifyEqual(out.shape.description, "Circle");
end

function testBestVsDistanceRowsMatchSweepCase(tc)
% Each distance's row is the diameter sweep at that distance, same units.
args = {"DiameterMin_um", 150, "DiameterMax_um", 600, "NDiameters", 5, "Shape", "square"};
out = pinhole.api.bestVsDistanceCase("ObjectDistanceMin_m", 0.2, "ObjectDistanceMax_m", 2, ...
    "NDistances", 2, "IncludeInfinity", false, args{:});
tc.verifyEqual(out.objectDistances_m, [0.2 2], 'RelTol', 1e-12);
one = pinhole.api.sweepCase(args{:}, "ObjectDistance_m", 2);
tc.verifyEqual(out.mtf50_cyc_per_mm(2, :), one.mtf50_cyc_per_mm, 'RelTol', 1e-9);
tc.verifyEqual(out.ee50_um(2, :), one.ee50_um, 'RelTol', 1e-9);
tc.verifyEqual(out.best.mtf50_um(2), one.best.mtf50_um, 'RelTol', 1e-9, 'AbsTol', 0);
tc.verifyEqual(out.shape.description, "Square");
end

function testBestVsDistanceReportsEdge(tc)
% A diameter range that misses the optimum gives NaN and says what to do.
out = pinhole.api.bestVsDistanceCase(ObjectDistanceMin_m=0.5, ObjectDistanceMax_m=1, ...
    NDistances=2, IncludeInfinity=false, DiameterMin_um=400, DiameterMax_um=600, NDiameters=5);
tc.verifyTrue(all(isnan(out.best.mtf50_um)));
tc.verifyEqual(out.bestAtEdge, true(1, 2));
tc.verifySubstring(out.message, "diameter range");
end

function testBestVsDistanceRejectsBadInput(tc)
f = @(varargin) pinhole.api.bestVsDistanceCase(varargin{:});
tc.verifyError(@() f(ObjectDistanceMin_m=0.001), 'pinhole:api:outOfRange');
tc.verifyError(@() f(ObjectDistanceMax_m=Inf), 'pinhole:api:outOfRange');
tc.verifyError(@() f(NDistances=1), 'pinhole:api:outOfRange');
tc.verifyError(@() f(ObjectDistanceMin_m=1, ObjectDistanceMax_m=1.1), 'pinhole:api:invalidInput');
tc.verifyError(@() f(DiameterMin_um=300, DiameterMax_um=310), 'pinhole:api:invalidInput');
tc.verifyError(@() f(NDistances=10, NDiameters=41), 'pinhole:api:invalidInput');     % too many PSFs
tc.verifyError(@() f(Source="EE", NDistances=5, NDiameters=15), 'pinhole:api:invalidInput');
tc.verifyError(@() f(Shape="hexagon"), 'pinhole:api:invalidChoice');
end

%% theoryCurves

function testTheoryCurvesInDisplayUnits(tc)
L = tc.TestData.L_mm * 1e-3; dObj = 1;
out = pinhole.api.theoryCurves(DiameterMin_um=20, DiameterMax_um=2000, NPoints=50, ...
    ObjectDistance_m=dObj, Source="EE");
lambda = 555e-9;                                    % broadband theory wavelength
D = out.diameters_um * 1e-6;
tc.verifyEqual(out.theoryWavelength_nm, 555);
tc.verifyEqual(out.diameters_um([1 end]), [20 2000], 'RelTol', 1e-12);
tc.verifyEqual(out.geometricBlur_um, D*(1 + L/dObj) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(out.airyDiameter_um, 2.44*lambda*L ./ D * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(out.effectiveDistance_mm, 1/(1/L + 1/dObj) * 1e3, 'RelTol', 1e-12);
tc.verifyEqual(out.crossover_um, sqrt(2.44*lambda*L/(1 + L/dObj)) * 1e6, 'RelTol', 1e-9);
end

%% Water (MediumIndex)

function testWaterInTheoryCurvesAndPsfCase(tc)
% MediumIndex n: the closed forms use the wavelength in water, lambda/n,
% and stay in um; the PSF shrinks with it.
L = tc.TestData.L_mm * 1e-3; n = 1.34; lambdaW = tc.TestData.lambda / n;
th = pinhole.api.theoryCurves(DiameterMin_um=20, DiameterMax_um=2000, NPoints=20, ...
    MediumIndex=n);
tc.verifyEqual(th.airyDiameter_um, 2.44*lambdaW*L ./ (th.diameters_um*1e-6) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(th.rayleigh_um, 1.9*sqrt(lambdaW*L) * 1e6, 'RelTol', 1e-9);
tc.verifyEqual(th.mediumIndex, n);

out = pinhole.api.psfCase(Diameter_um=30, MediumIndex=n);
v50 = fzero(@(v) 0.5 - besselj(0,v)^2 - besselj(1,v)^2, 1.6);
tc.verifyEqual(out.metrics.ee50_um, 2*v50*lambdaW*L/(pi*30e-6) * 1e6, 'RelTol', 0.03);
tc.verifyEqual(out.theory.crossover_um, sqrt(2.44*lambdaW*L) * 1e6, 'RelTol', 1e-9);
cutoff = 30e-6 / (lambdaW * L) * 1e-3;              % diffraction cutoff in water, cyc/mm
tc.verifyGreaterThan(max(out.mtf.freq_cyc_per_mm), 1.1 * cutoff);
tc.verifyLessThanOrEqual(max(out.mtf.freq_cyc_per_mm), 1.2 * cutoff);
tc.verifyEqual(out.mediumIndex, n);
end

function testWaterInSweeps(tc)
% The best diameter scales as sqrt(lambda/n): 229.1 um in air becomes
% 229.1/sqrt(1.34) = 197.9 um in water (L = 50 mm, 550 nm, infinity).
n = 1.34;
out = pinhole.api.sweepCase(DiameterMin_um=130, DiameterMax_um=300, NDiameters=11, MediumIndex=n);
tc.verifyEqual(out.best.mtf50_um, 229.1/sqrt(n), 'RelTol', 0.03);
tc.verifyEqual(out.mediumIndex, n);
far = pinhole.api.bestVsDistanceCase(ObjectDistanceMin_m=1, ObjectDistanceMax_m=2, ...
    NDistances=2, IncludeInfinity=true, DiameterMin_um=130, DiameterMax_um=300, ...
    NDiameters=9, MediumIndex=n);
tc.verifyEqual(far.best.mtf50_um(end), 229.1/sqrt(n), 'RelTol', 0.03);
tc.verifyEqual(far.mediumIndex, n);
end

%% photonCase (photon noise) and the Nautilus values

function testPhotonCaseCountsPhotonsInDisplayUnits(tc)
% N = (10^lit * bandwidth) * open area * (pi d^2/4)/L^2 * dt * efficiency,
% from display units (lit, nm, um, mm, ms); and the cutoff is
% pinhole.photonLimit applied to the pinhole.pupilMTF of that pinhole, in SI.
args = {"ImageDistance_mm", 8.7, "Wavelength_nm", 465, "MediumIndex", 1.34, ...
    "Shape", "oval"};
light = {"ReceptorDiameter_um", 5, "IntegrationTime_ms", 50, "Efficiency", 0.4, ...
    "Bandwidth_nm", 100, "Contrast", 1, "Threshold", 1};
out = pinhole.api.photonCase(args{:}, light{:}, DiameterMin_um=200, DiameterMax_um=2000, ...
    NDiameters=5, RadianceMin_lit=10, RadianceMax_lit=14, NRadiances=3);
tc.verifyEqual(out.radiances_lit, [10 12 14], 'RelTol', 1e-12);
tc.verifyEqual(out.diameters_um([1 end]), [200 2000], 'RelTol', 1e-12);
D = out.diameters_um * 1e-6;
area = pinhole.aperture("oval").openFraction * D.^2;
N = (10.^out.radiances_lit' * 100) .* area * (pi*(5e-6)^2/4) / (8.7e-3)^2 * 0.05 * 0.4;
tc.verifyEqual(out.photonsPerReceptor, N, 'RelTol', 1e-9);
tc.verifySize(out.cutoff_cyc_per_deg, [3 5]);

m = pinhole.pupilMTF(pinhole.aperture("oval").mask, 2e-3, 8.7e-3, Inf, 465, ...
    MediumIndex=1.34);
p = pinhole.photonLimit(m.freq.', m.mtf.', area(end), 8.7e-3, 10^14 * 100, ...
    ReceptorDiameter=5e-6, IntegrationTime=0.05, Efficiency=0.4);
tc.verifyGreaterThan(p.cutoffPerDegree, 0);
% photonCase samples the MTF at fewer frequencies (faster): within 1%
tc.verifyEqual(out.cutoff_cyc_per_deg(3, 5), p.cutoffPerDegree, 'RelTol', 0.01);
tc.verifyEqual(out.minSeparableAngle_deg, 1 ./ (2*out.cutoff_cyc_per_deg), 'RelTol', 1e-12);
end

function testPhotonCaseBestDiameterGrowsInDimLight(tc)
% Less light: the best pinhole is larger and resolves less.
out = pinhole.api.photonCase(DiameterMin_um=40, DiameterMax_um=4000, NDiameters=15, ...
    RadianceMin_lit=9, RadianceMax_lit=17, NRadiances=3);
best = out.best.diameter_um;
tc.verifyTrue(isfinite(best(end)), "the bright-light optimum is inside the range");
finite = isfinite(best);
tc.verifyTrue(issorted(best(finite), 'descend'));
tc.verifyTrue(issorted(out.best.cutoff_cyc_per_deg(finite), 'ascend'));
end

function testPhotonCaseContrastAndThresholdActAsLight(tc)
% Only k/C matters, and it acts as light: C = 0.5 is the same as 2*log10(2)
% lit less light, and so is k = 2.
common = {"DiameterMin_um", 100, "DiameterMax_um", 1000, "NDiameters", 5, ...
    "NRadiances", 3};
s = 2*log10(2);
a = pinhole.api.photonCase(common{:}, RadianceMin_lit=12, RadianceMax_lit=14, Contrast=0.5);
b = pinhole.api.photonCase(common{:}, RadianceMin_lit=12-s, RadianceMax_lit=14-s);
c = pinhole.api.photonCase(common{:}, RadianceMin_lit=12, RadianceMax_lit=14, Threshold=2);
tc.verifyEqual(a.cutoff_cyc_per_deg, b.cutoff_cyc_per_deg, 'RelTol', 1e-9);
tc.verifyEqual(c.cutoff_cyc_per_deg, b.cutoff_cyc_per_deg, 'RelTol', 1e-9);
end

function testPhotonCaseDepthBandsAndNautilusPreset(tc)
out = pinhole.api.photonCase(DiameterMin_um=200, DiameterMax_um=2000, NDiameters=5, ...
    NRadiances=2, DepthRanges_m=[160 225; 489 700], ...
    SurfaceRadiance_lit=17.5, Attenuation_per_m=0.025);
tc.verifyEqual(out.depthRanges_m, [160 225; 489 700]);
tc.verifyEqual(out.depthRanges_lit, 17.5 - 0.025*[160 225; 489 700]/log(10), 'RelTol', 1e-12);
n = pinhole.api.init().nautilus;
p = pinhole.nautilus();
tc.verifyEqual(n.ImageDistance_mm, p.imageDistance * 1e3, 'RelTol', 1e-12);
tc.verifyEqual(n.PupilRange_um, p.pupilRange * 1e6, 'RelTol', 1e-12);
tc.verifyEqual(n.ReceptorDiameter_um, p.receptorDiameter * 1e6, 'RelTol', 1e-12);
tc.verifyEqual(n.IntegrationTime_ms, p.integrationTime * 1e3, 'RelTol', 1e-12);
tc.verifyEqual(n.Efficiency, p.efficiency, 'RelTol', 1e-12);
tc.verifyEqual(n.Bandwidth_nm, p.bandwidth, 'RelTol', 1e-12);
tc.verifyEqual(n.ReceptorDiameter_um, 8.03, 'AbsTol', 0.01);     % um, not m
tc.verifyEqual(n.Estimated, ["IntegrationTime_ms" "Efficiency" ...
    "SurfaceRadiance_lit" "Attenuation_per_m"]);
tc.verifyTrue(startsWith(n.Basis.IntegrationTime_ms, "estimate:"));
tc.verifyTrue(startsWith(n.Basis.ImageDistance_mm, "measured:"));
tc.verifyTrue(contains(n.Basis.Efficiency, "transduction - estimate:"));
tc.verifyEqual(n.MediumIndex, 1.34);
tc.verifyEqual(n.Wavelength_nm, 465);
tc.verifyEqual(n.DepthRanges_m, p.daytimeDepths);
end

function testPhotonCaseRejectsBadInput(tc)
f = @(varargin) pinhole.api.photonCase(varargin{:});
tc.verifyError(@() f(RadianceMin_lit=15, RadianceMax_lit=12), 'pinhole:api:invalidInput');
tc.verifyError(@() f(Efficiency=2), 'pinhole:api:outOfRange');
tc.verifyError(@() f(Contrast=0), 'pinhole:api:outOfRange');
tc.verifyError(@() f(NRadiances=1), 'pinhole:api:outOfRange');
tc.verifyError(@() f(DepthRanges_m=[200 100]), 'pinhole:api:invalidInput');
end

function testWaterRangeAndRender(tc)
tc.verifyError(@() pinhole.api.psfCase(MediumIndex=0.9), 'pinhole:api:outOfRange');
tc.verifyError(@() pinhole.api.psfCase(MediumIndex=2), 'pinhole:api:outOfRange');
tc.verifyError(@() pinhole.api.renderCase(MediumIndex=1.34), 'pinhole:api:invalidInput');
info = pinhole.api.init();
tc.verifyEqual(info.limits.MediumIndex, [1 1.6]);
end

%% renderCase

function testRenderCaseGeometryAndEdgeCheck(tc)
% Image width on the film is 2 L tan(fov/2); scene width 2 dObj tan(fov/2).
% Slanted-edge MTF50 agrees with the PSF MTF50 to within 5% (WORKLOG).
out = pinhole.api.renderCase(Scene="slanted-edge", FieldOfView_deg=16, ...
    Diameter_um=225, ObjectDistance_m=1);
tc.verifyEqual(out.imageWidth_mm, 2*50*tand(8), 'RelTol', 0.02);
tc.verifyEqual(out.sceneWidth_m, 2*1*tand(8), 'RelTol', 1e-12);
tc.verifyEqual(out.imageX_mm, [-1 1] * out.imageWidth_mm/2, 'RelTol', 1e-12);
tc.verifyClass(out.image, 'uint8');
tc.verifyEqual(size(out.image, 3), 3);
tc.verifyEqual(out.edgeMTF50_cyc_per_mm, out.psfMTF50_cyc_per_mm, 'RelTol', 0.05);
tc.verifyTrue(isa(out.oi, 'struct') && strcmp(out.oi.type, 'opticalimage'));
end

function testRenderCaseAtInfinity(tc)
out = pinhole.api.renderCase(Scene="star-pattern", Diameter_um=229);
tc.verifyEqual(out.sceneWidth_m, Inf);
tc.verifyTrue(isnan(out.edgeMTF50_cyc_per_mm));
tc.verifyError(@() pinhole.api.renderCase(Scene="moon"), 'pinhole:api:invalidChoice');
end

function testRenderCaseImageFile(tc)
% A user's image: shrunk to the chosen number of rows, with the same
% geometry as the built-in scenes (degrees in, mm and m out).
file = fullfile(isetRootPath, 'data', 'images', 'rgb', 'zebra.jpg');
out = pinhole.api.renderCase(Scene="image-file", ImageFile=file, ImageRows=256, ...
    FieldOfView_deg=16, Diameter_um=229, ObjectDistance_m=1);
tc.verifyEqual(size(out.sceneImage, 1), 256);
tc.verifyEqual(size(out.sceneImage, 3), 3);
tc.verifyEqual(out.sceneWidth_m, 2*1*tand(8), 'RelTol', 1e-12);
tc.verifyEqual(out.imageWidth_mm, 2*50*tand(8), 'RelTol', 0.02);
tc.verifySubstring(out.description, "zebra.jpg");
tc.verifyTrue(isnan(out.edgeMTF50_cyc_per_mm));
end

function testRenderCaseRejectsBadImageFiles(tc)
folder = scratchFolder(tc);
heic = fullfile(folder, 'photo.heic');
writeBytes(heic, 'not really a HEIC file');
fake = fullfile(folder, 'notes.png');
writeBytes(fake, 'plain text, not a PNG');
cmyk = fullfile(folder, 'print.tif');
writeCmykTiff(cmyk);

render = @(varargin) pinhole.api.renderCase("Scene", "image-file", varargin{:});
tc.verifyError(@() render(), 'pinhole:api:invalidInput');
tc.verifyError(@() render(ImageFile=fullfile(folder, 'missing.jpg')), 'pinhole:api:fileNotFound');
tc.verifyError(@() render(ImageFile=heic), 'pinhole:api:unsupportedFile');
tc.verifyError(@() render(ImageFile=cmyk), 'pinhole:api:unsupportedFile');
tc.verifyError(@() render(ImageFile=fake), 'pinhole:api:unreadableImage');
tc.verifyError(@() render(ImageRows=300), 'pinhole:api:invalidChoice');
for file = [string(heic) string(fake)]
    try
        render(ImageFile=file);
        tc.verifyFail("Expected an error for " + file);
    catch err
        tc.verifySubstring(err.message, "JPEG or PNG");
    end
end
end

%% Shapes

function testPsfCaseSlitInDisplayUnits(tc)
% D = 40 um vertical slit (8 x 38.4 um), Fraunhofer: MTF50 along x and y
% are w/(2 lambda L) and h/(2 lambda L); areas in um^2.
L = tc.TestData.L_mm * 1e-3; lambda = tc.TestData.lambda;
w = 8e-6; h = 38.4e-6;
out = pinhole.api.psfCase(Diameter_um=40, Shape="slit-vertical", PupilSamples=256);
tc.verifyEqual(out.metrics.mtf50x_cyc_per_mm, w/(2*lambda*L) * 1e-3, 'RelTol', 0.04);
tc.verifyEqual(out.metrics.mtf50y_cyc_per_mm, h/(2*lambda*L) * 1e-3, 'RelTol', 0.04);
tc.verifyEqual(out.shape.openArea_um2, 8 * 38.4, 'RelTol', 0.01);
tc.verifyEqual(out.shape.equalAreaDiameter_um, sqrt(4 * 8 * 38.4 / pi), 'RelTol', 0.01);
tc.verifyEqual(out.shape.minOpening_um, 8, 'RelTol', 0.02);
tc.verifyEqual(out.shape.x_um, [-20 20]);
tc.verifyEqual(out.metrics.peakGain, (w*h/(lambda*L))^2, 'RelTol', 0.05);
tc.verifyEqual(numel(out.mtf.valuesX), numel(out.mtf.freq_cyc_per_mm));
tc.verifyLessThanOrEqual(size(out.shape.image, 1), 256);
end

function testCircleShapeOutputs(tc)
out = pinhole.api.psfCase(Diameter_um=229);
tc.verifyEqual(out.shape.openArea_um2, pi/4 * 229^2, 'RelTol', 1e-12);
tc.verifyEqual(out.shape.equalAreaDiameter_um, 229, 'RelTol', 1e-12);
tc.verifyEqual(out.metrics.mtf50x_cyc_per_mm, out.metrics.mtf50_cyc_per_mm, 'RelTol', 0.03);
end

function testShapeFileRules(tc)
folder = scratchFolder(tc);
thin = fullfile(folder, 'thin.png');               % a slit 1/64 of D wide
m = false(64); m(8:57, 32) = true;
imwrite(m, thin);
photo = fullfile(folder, 'shape.jpg');
imwrite(uint8(255 * m), photo);
psf = @(varargin) pinhole.api.psfCase("Shape", "mask-file", varargin{:});
tc.verifyError(@() psf(), 'pinhole:api:invalidInput');
tc.verifyError(@() psf(ShapeFile=fullfile(folder, 'none.png')), 'pinhole:api:fileNotFound');
tc.verifyError(@() psf(ShapeFile=photo), 'pinhole:api:unsupportedFile');
tc.verifyError(@() psf(ShapeFile=thin), 'pinhole:api:shapeSampling');   % 2 samples wide
out = psf(ShapeFile=thin, PupilSamples=512, Diameter_um=500, NPixels=2048);  % 8 samples
tc.verifyEqual(out.shape.minOpening_um, 500/64, 'RelTol', 0.02);
end

function testSweepAndRenderTakeAShape(tc)
out = pinhole.api.sweepCase(DiameterMin_um=150, DiameterMax_um=600, NDiameters=5, ...
    Shape="bar-horizontal");
tc.verifySize(out.mtf50x_cyc_per_mm, [1 5]);
% Small bar: diffraction, sharper along x (its long side). Same numbers as
% psfCase at one of the diameters.
tc.verifyGreaterThan(out.mtf50x_cyc_per_mm(1), out.mtf50y_cyc_per_mm(1));
one = pinhole.api.psfCase(Diameter_um=out.diameters_um(3), Shape="bar-horizontal");
tc.verifyEqual(out.mtf50x_cyc_per_mm(3), one.metrics.mtf50x_cyc_per_mm, 'RelTol', 1e-9);
tc.verifyEqual(out.mtf50y_cyc_per_mm(3), one.metrics.mtf50y_cyc_per_mm, 'RelTol', 1e-9);
tc.verifyTrue(isfield(out.best, 'mtf50y_um'));
tc.verifyEqual(out.shape.description, "Bar-horizontal");
r = pinhole.api.renderCase(Scene="star-pattern", Diameter_um=229, Shape="two-pinholes");
tc.verifyEqual(r.shape.description, "Two-pinholes");
tc.verifyClass(r.image, 'uint8');
end

%% bestTable

function testBestTableHasPublishedHeadline(tc)
T = pinhole.api.bestTable();
row = T(T.dObj_m == Inf & T.spectrum == "550 nm", :);
tc.verifyEqual(height(row), 1);
tc.verifyEqual(row.bestMTF50_um, 229.1);
tc.verifyEqual(row.rayleigh_um, 315.1);
end

%% Helpers

function writeBytes(file, text)
%WRITEBYTES Write text to a file (for files that only pretend to be images).
fid = fopen(file, 'w');
closer = onCleanup(@() fclose(fid));
fwrite(fid, text);
end

function writeCmykTiff(file)
%WRITECMYKTIFF A small CMYK (print) TIFF, which imwrite cannot write.
t = Tiff(file, 'w');
closer = onCleanup(@() close(t));
tags = struct('ImageLength', 8, 'ImageWidth', 8, ...
    'Photometric', Tiff.Photometric.Separated, 'InkSet', Tiff.InkSet.CMYK, ...
    'SamplesPerPixel', 4, 'BitsPerSample', 8, ...
    'PlanarConfiguration', Tiff.PlanarConfiguration.Chunky, ...
    'Compression', Tiff.Compression.None);
t.setTag(tags);
t.write(zeros(8, 8, 4, 'uint8'));
end
