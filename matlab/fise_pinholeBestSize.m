%% What is the best pinhole size?
% Section 9.3.3 compares two kinds of blur in a pinhole camera.  A large
% pinhole casts a large shadow of itself (geometric blur); a small pinhole
% spreads the light by diffraction (the Airy disk).  The script
% fise_diffraction finds the diameter at which the two blur sizes are equal.
%
% Equal blur sizes are a useful estimate, but they are not an image.  In
% this tutorial we compute the point spread function of the pinhole with
% both effects at once, render images, and measure sharpness.  We then
% compare the best diameter with the 9.3.3 crossover and with Lord
% Rayleigh's classic rule d = 1.9*sqrt(lambda*L).
%
% Book sections: 7.2 Pinhole optics; 9.3 Sources of blur.
%
% See also fise_diffraction, fise_oiAperture, t_opticsAiryDisk,
% s_pinholeSweep, s_pinholeRender.

%%
startup_pinhole;
ieInit;

%% The pinhole camera has no focus
% A lens camera brings one object distance into sharp focus.  A pinhole
% camera has no best-focus plane: the image is formed at whatever distance
% L we put the film.  L sets the magnification, so we fix it (50 mm) and
% let the object distance vary.

L = 0.050;      % pinhole-to-image distance (m)
waveNM = 550;   % wavelength (nm)

%% The blur-size argument (Section 9.3.3)
% The geometric blur from a point at distance dObj is the shadow of the
% pinhole, D*(1 + L/dObj).  The Airy disk diameter is 2.44*lambda*L/D.
% They are equal at D = sqrt(2.44*lambda*L/(1 + L/dObj)).

t = pinhole.theory(1, L, Inf, waveNM);
fprintf('Crossover (object at infinity): %.0f um\n', t.crossoverD*1e6);
fprintf('Rayleigh 1.9*sqrt(lambda*L):    %.0f um\n', t.rayleighD*1e6);

%% A wavefront model of the pinhole
% ISETCam's wavefront optics describes an aperture plus a phase error over
% the aperture.  For a pinhole:
%
% * The aperture is the pinhole, diameter D.
% * The light from a point at distance dObj reaches the pinhole as a
%   diverging spherical wave.  Without a lens nothing converges it onto the
%   film at L.  Relative to a wave that would converge at L, the phase
%   error is (1/L + 1/dObj) diopters of defocus.
%
% So the pinhole is a "lens" with focal length L, pupil D, and defocus
% 1/L + 1/dObj.  The defocus produces the geometric blur and the aperture
% produces the diffraction, in one calculation.  (In the paraxial
% approximation this is exactly the Fresnel diffraction pattern of the
% pinhole; the unit tests check it against the closed-form Fresnel result.)

D = 0.25e-3;   % a 250 micron pinhole
[wvf, info] = pinhole.createWvf(D, L, Inf, waveNM);
fprintf('Defocus %.1f diopters; PSF sample spacing %.1f um\n', ...
    info.defocusDiopters, info.dx*1e6);
wvfPlot(wvf, 'psf', 'unit', 'um', 'wave', waveNM, 'plot range', 400);

%% Three pinholes
% Here are the PSFs of a pinhole that is too small, about right, and too
% large.  The small one is an Airy pattern; the large one is a nearly
% uniform disk (the pinhole's shadow) with diffraction ripples at its edge.

Dlist = [80 250 750] * 1e-6;
ieFigure([], 'wide');
for ii = 1:numel(Dlist)
    w = pinhole.createWvf(Dlist(ii), L, Inf, waveNM);
    psf = wvfGet(w, 'psf');  x = wvfGet(w, 'psf support', 'um');
    subplot(1, 3, ii);
    imagesc(x, x, psf/max(psf(:))); axis image; colormap(gray);
    xlim([-600 600]); ylim([-600 600]);
    title(sprintf('D = %.0f \\mum', Dlist(ii)*1e6)); xlabel('\mum');
end

%% Measuring sharpness
% We summarize each PSF with three numbers (pinhole.psfMetrics):
%
% * MTF50: the spatial frequency at which image contrast falls to half.
%   Bigger is sharper.  This is our headline measure.
% * EE50: the diameter of the circle that holds half of the PSF energy.
%   Smaller is sharper.
% * Axial gain: how bright the image of a point is at its center.  This is
%   the criterion Lord Rayleigh used.
%
% We sweep the diameter at three object distances.  (s_pinholeSweep runs
% a finer sweep with more distances, three wavelengths and white light.)

Dsweep = logspace(log10(60e-6), log10(1200e-6), 25);
dObj   = [0.1 1 Inf];
res = pinhole.sweep(Dsweep, L, dObj, Waves=waveNM, MonoWaves=waveNM, Sources={});

%% The best diameter
% The best diameter is the peak of the MTF50 curve.

st = pinhole.plotStyle();
fig = ieFigure;
ax = axes(fig); hold(ax, 'on');
for iO = 1:numel(dObj)
    plot(ax, Dsweep*1e6, res.mono.mtf50(:, iO), '-', 'Color', st.series(iO,:), ...
        'LineWidth', 2, 'Marker', st.markers{iO}, 'MarkerFaceColor', 'w');
end
xline(ax, t.crossoverD*1e6, ':', 'Crossover (\infty)', 'LineWidth', 1.5);
xline(ax, t.rayleighD*1e6, '--', 'Rayleigh', 'LineWidth', 1.5);
set(ax, 'XScale', 'log'); grid(ax, 'on');
xlabel(ax, 'Pinhole diameter (\mum)'); ylabel(ax, 'MTF50 (cycles/mm)');
legend(ax, {'0.1 m', '1 m', '\infty'}, 'Location', 'northeast');
title(ax, sprintf('L = %.0f mm, %d nm', L*1e3, waveNM));

fprintf('\n  dObj      best MTF50   best EE50   brightest   crossover   (um)\n');
for iO = 1:numel(dObj)
    tt = pinhole.theory(1, L, dObj(iO), waveNM);
    fprintf('  %6g    %8.0f     %8.0f    %8.0f    %8.0f\n', dObj(iO), ...
        res.best.mono.mtf50(iO)*1e6, res.best.mono.ee50(iO)*1e6, ...
        res.best.mono.axialGain(iO)*1e6, tt.crossoverD*1e6);
end
fprintf('  Rayleigh: %.0f um for every object distance\n', t.rayleighD*1e6);

%% What we learn
% * The blur-size crossover is a good first estimate, but the PSF does not
%   simply add the two blurs.  Near the best size the pinhole passes about
%   one Fresnel zone and the PSF is neither an Airy pattern nor a shadow.
% * The MTF50-best pinhole is about 12% smaller than the crossover at every
%   object distance, about 1.38*sqrt(lambda*Leff).  The EE50-best pinhole
%   is close to the crossover itself.
% * Different definitions of "sharp" give different best sizes.
%   Rayleigh's rule (1.9*sqrt(lambda*L)) is close to the pinhole that
%   makes a point image brightest, 2*sqrt(lambda*L): exactly one open
%   Fresnel zone.  It is about 40% larger than the MTF50 optimum.
% * Nearby objects need a smaller pinhole.  Only the effective distance
%   Leff = 1/(1/L + 1/dObj) enters the phase, and the best size scales as
%   sqrt(lambda*Leff).  Rayleigh's rule uses L and so ignores object
%   distance.
% * Longer wavelengths need larger pinholes, as sqrt(lambda).  For white
%   light the best size is close to the 555 nm value (see s_pinholeSweep).

%% Rendering images
% To see the difference in an image, run s_pinholeRender.  It renders a
% scene and a slanted edge through the three pinholes with oiCompute and
% checks that the slanted-edge MTF50 matches the PSF calculation.
