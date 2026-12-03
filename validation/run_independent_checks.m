%% run_independent_checks  Reference values for validating the Pinhole Explorer
%
% Computes the values in the results sheet of docs/validation-procedure.md
% with pinholeReference.m, which uses only base MATLAB (no ISETCam, none of
% matlab/+pinhole, no FFTs).  Run it with `make reference`, or in any
% MATLAB from this folder:
%
%   cd validation
%   restoredefaultpath      % make sure no ISETCam or +pinhole is on the path
%   run_independent_checks
%
% Takes about 1-3 minutes.  Then compare each printed value with the
% Pinhole Explorer, as described in the procedure.

assert(isempty(which('wvfCreate')), ...
    'ISETCam is on the path. Run restoredefaultpath first, so the check is independent.');
assert(isempty(which('pinhole.createWvf')), ...
    'The +pinhole package is on the path. Run restoredefaultpath first.');

L = 0.050;           % pinhole-to-image distance (m)
um = 1e6;

%% A. Single cases (compare with "Compute PSF and theory")
cases = [ ...   % D (um), dObj (m), wavelength (nm)
    229   Inf  550
     30   Inf  550
   1500   0.1  550
    150  0.25  550
    300  0.25  550
    300   Inf  550
    229     1  450
    229     1  650];

fprintf('\nA. Single cases, L = 50 mm\n');
fprintf('%6s %6s %5s | %9s %9s %9s %9s %9s | %8s %8s %8s\n', 'D_um', 'dObj', 'nm', ...
    'MTF50', 'EE50_um', 'axial', 'axialExa', 'peak', 'cross_um', 'airy_um', 'geom_um');
for i = 1:size(cases, 1)
    D = cases(i,1) / um; dObj = cases(i,2); w = cases(i,3);
    r = pinholeReference(D, L, dObj, w);
    fprintf('%6.0f %6g %5.0f | %9.4f %9.2f %9.4f %9.4f %9.4f | %8.2f %8.2f %8.2f\n', ...
        D*um, dObj, w, r.mtf50, r.ee50*um, r.axialGain, r.axialGainExact, r.peakGain, ...
        r.crossoverD*um, r.airyDiam*um, r.geomBlur*um);
end

%% B. Best diameters (compare with "Run sweep" and the precomputed table)
best = [ ...   % dObj (m), wavelength (nm)
    Inf 550
    Inf 450
    Inf 650
      1 550
    0.1 550];

fprintf('\nB. Best diameter by MTF50 and by EE50 (fminbnd), L = 50 mm\n');
fprintf('%6s %5s | %12s %12s | %10s %10s %10s\n', 'dObj', 'nm', 'bestMTF50_um', ...
    'bestEE50_um', 'cross_um', 'oneZone_um', 'rayl_um');
opt = optimset('TolX', 1e-5);
for i = 1:size(best, 1)
    dObj = best(i,1); w = best(i,2);
    t = pinholeReference(1e-4, L, dObj, w, PSF=false);
    bracket = log(t.crossoverD * [0.6 1.4]);
    xM = fminbnd(@(x) -pinholeReference(exp(x), L, dObj, w, PSF=false).mtf50, ...
        bracket(1), bracket(2), opt);
    xE = fminbnd(@(x) pinholeReference(exp(x), L, dObj, w).ee50, ...
        bracket(1), bracket(2), opt);
    fprintf('%6g %5.0f | %12.1f %12.1f | %10.1f %10.1f %10.1f\n', dObj, w, ...
        exp(xM)*um, exp(xE)*um, t.crossoverD*um, t.oneZoneD*um, t.rayleighD*um);
end
%% C. Non-circular pinholes (compare with Shape "slit-vertical")
% The built-in vertical slit is 0.2 D wide and 0.96 D tall
% (matlab/+pinhole/aperture.m); rectangleReference is exact for it.
slits = [ ...   % D (um), dObj (m)
     40   Inf
    229   Inf
    500   Inf
    500  0.25
   1000     1];

fprintf('\nC. Vertical slit (0.2 D x 0.96 D), 550 nm, L = 50 mm\n');
fprintf('%6s %6s | %10s %10s | %12s\n', 'D_um', 'dObj', 'MTF50x', 'MTF50y', 'openArea_um2');
for i = 1:size(slits, 1)
    D = slits(i,1) / um; dObj = slits(i,2);
    r = rectangleReference(0.2 * D, 0.96 * D, L, dObj, 550);
    fprintf('%6.0f %6g | %10.4f %10.4f | %12.1f\n', D*um, dObj, r.mtf50x, r.mtf50y, ...
        r.openArea * um^2);
end
fprintf('\nDone. Record these in the results sheet (docs/validation-procedure.md).\n');
