# Worklog: Pinhole camera, what is the best pinhole size?

Analysis for a figure and tutorial in FISE Section 9.3.3
([Foundations of Image Systems Engineering](https://wandell.github.io/FISE-git/)).
The entries below record what was done and why, in order.

## 2026-11-30: Planning

**Actions**
- Read the starting code: `isetfise/fise/02Optics/fise_diffraction.m`,
  `isetfise/fise/02Optics/fise_oiAperture.m`, `isetcam/tutorials/optics/t_opticsAiryDisk.m`.
- Read the ISETCam wavefront internals the model depends on: `wvfCreate`, `wvfSet`/`wvfGet`
  (sampling, focal length), `wvfComputePupilFunction` (how defocus and the aperture enter),
  `wvfComputePSF`, `wvf2optics`, `oiCompute` → `opticsSICompute` → `opticsPSF/oiApplyPSF`,
  `opticsGet('image distance')`, `ISO12233`.
- Wrote the plan and questions, which the user approved with these answers:
  - L fixed at 50 mm; only the object distance varies. Varying L is an open item.
  - Headline metric is MTF50, with EE50 as the PSF width and axial (on-axis) gain to connect with
    Rayleigh. FWHM was dropped because the pinhole PSF near the optimum can have a central dip
    or strong rings, which make FWHM jump.
  - Report both per-wavelength (450/550/650 nm) and broadband (white light) results.
  - Slanted edge (MTF cross-check) plus a natural image for display.
  - MATLAB may be run in batch mode (`matlab -batch`), with `MATLAB_PREFDIR` pointed at a
    git-ignored `.matlab_prefs/` folder inside the repo. The user accepted that MATLAB may still
    write temp/log files to the system temp folder.

**Decisions**
- Work on branch `feature/pinhole-analysis`; small commits; `main` only through a PR.
- Lengths in meters, wavelengths in nm (the ISETCam convention).
- Code goes in a MATLAB package `+pinhole/` so names cannot collide with ISETCam functions.
- `arguments` blocks play the role of type hints; every public function has help text.
- Figures go to `figures/` inside the repo, not to `fiseBookPath` as ISETFise scripts do, so that
  nothing is written outside the repository. This is a deliberate departure from ISETFise practice.
- No new dependencies beyond ISETCam and ISETFise.

## 2026-11-30: The pinhole wavefront model

**Physics decision: pinhole = lens of focal length L with (1/L + 1/dObj) diopters of defocus.**
A point at distance dObj sends a diverging spherical wave to the pinhole. The paraxial (Fresnel)
field on the image plane at L is

    U(x) ∝ ∫ P(r) exp(iπ r²/λ · (1/dObj + 1/L)) exp(−2πi x·r/(λL)) dr,

that is, a Fourier transform at scale λL of the pupil times a quadratic phase. ISETCam's wavefront
model computes exactly this for a lens with focal length L, pupil D, and Zernike defocus of
(1/L + 1/dObj) diopters (`wvfDefocusDioptersToMicrons`). Consequences:
- Geometric blur (defocus) and diffraction (aperture) come from one coherent calculation. We do
  not convolve a disk with an Airy pattern.
- The model is already the paraxial Fresnel PSF, so stretch goal (a) is partly answered by
  construction. What remains for (a) is the non-paraxial (Rayleigh–Sommerfeld) check; see Open
  Items.
- L and dObj enter the phase only through Leff = 1/(1/L + 1/dObj).
- ISETCam's sign convention is exp(−i2πW/λ), the conjugate of the physical pinhole phase. For a
  symmetric pupil the PSF intensity is identical. For a non-symmetric pupil the PSF is rotated
  180°, which is also how a pinhole inverts the image. Recheck this when non-circular shapes are
  added.

**Sampling decision (`pinhole.createWvf`).** The PSF sample spacing dx is chosen for each pinhole
so that both of these hold:
- The pinhole spans at least `PupilSamples` pupil samples at the longest wavelength
  (dx ≥ Np·λ·L/(D·N)).
- The PSF window N·dx is at least `FieldFactor` = 4 times max(geometric blur, Airy diameter).
  This also prevents the defocus phase from aliasing in the pupil, since the condition is
  N·dx > D(1 + L/dObj).

The `'psf'` sample-interval domain keeps dx identical at every wavelength, so per-wavelength PSFs
can be summed into a broadband PSF without resampling. The measured wavelength is set to the
longest wavelength.

**ISETCam quirk.** `wvfSet(wvf,'calc wavelengths',[450 550 650])` reads a 3-element *row* vector
as an S-format `[start step n]` spec. Wavelengths are therefore passed as a column (`waveNM(:)`).

**Metrics (`pinhole.psfMetrics`).**
- MTF50 comes from the radially averaged |OTF|. The radial average means the same code works for
  non-circular pinholes later.
- EE50 is centered on the centroid.
- `peakGain` uses the PSF maximum and `axialGain` uses the center sample. Both are normalized so
  they equal image irradiance divided by incident irradiance (unit-volume PSF × pinhole area).
- The two differ when about two Fresnel zones are open and the center goes dark. A test exposed
  this, and `axialGain` was added as a result.
- Best diameter (`pinhole.bestDiameter`): a parabola through the best sample and its neighbors in
  log D. It returns NaN when the optimum lies at the edge of the sweep.

**Validation (`tests/test_pinhole.m`, 8 tests, all pass).**
- The crossover makes geometric blur equal the Airy diameter, and equals 1.56√(λL) at infinity.
- Airy limit (D = 30 µm): EE50 matches 2·v₅₀·λL/(πD) with v₅₀ = 1.68 from
  1 − J0² − J1² = 0.5, to within 3%. My first test hard-coded v₅₀ = 1.616, which was wrong; it is
  now computed with `fzero`.
- Geometric limit (D = 1.5 mm, dObj = 0.1 m): EE50 matches geomBlur/√2, to within 5%.
- **Exact Fresnel check:** on-axis gain matches (Leff/L)²·4·sin²(πa²/(2λLeff)) for dObj = 0.25 m
  and ∞, to within 3%. This validates the defocus convention, the absolute scale and the
  finite-distance geometry together.
- Grid convergence: doubling N and the pupil samples changes MTF50 and EE50 by less than 2%.
- Sampling finding: near a Fresnel zero the on-axis value is very sensitive to how the hard
  pinhole edge is sampled. The error falls as about 1/PupilSamples (8.7% at 64, 3.5% at 128,
  1.5% at 256, 0.4% at 512 for D = 380 µm, dObj = 0.25 m). The default was raised from 64 to 128,
  and the Fresnel test uses 512.

## 2026-11-30: Rendering images

**Geometry decision (`pinhole.renderScene`).** `oiCompute` places the image at the thin-lens
distance 1/(1/f − 1/sceneDistance), and `oiApplyPSF` rebuilds the wvf from the oi focal length and
f-number. A pinhole forms its image at L for every object distance, and its magnification depends
only on angles. So:
- wvf focal length = L and f-number = L/D, so that the calc pupil is D;
- the ISETCam scene distance is set to 10⁶ m, so the thin-lens image distance is L;
- the scene field of view is the angle the object subtends at the pinhole;
- the physical object distance enters only through the defocus term.

`renderScene` warns when fewer than 32 samples span the pinhole, or when the image is not much
larger than the blur.

**Cross-check.** The slanted-edge scene uses an equal-energy illuminant, so the MTF50 of its
illuminance image (ISO 12233) is compared with the MTF50 of the luminance-weighted, equal-energy
broadband PSF.

## 2026-12-01: Sweep, fixes found while running it

- **Full sweep run** (`s_pinholeSweep`). It covers 40 diameters (50–1500 µm, log-spaced) and
  5 object distances, with one 13-wavelength wvf (400:25:700 nm) per pair, and takes about
  9 minutes. Results are in `results/sweep.mat` (git-ignored) and `results/bestDiameters.csv`
  (committed).
- **Bug: wrong "brightest point" optimum.** The first table reported 571 µm at ∞ and 550 nm,
  against a theory value of 332 µm. On-axis gain ≈ 4·sin²(πa²/2λLeff) has maxima of equal height
  at 1, 3, 5… open Fresnel zones, and the global argmax picked a later one. Fix: a `'firstmax'`
  rule in `pinhole.bestDiameter`. The best-diameter step was also moved into `pinhole.findBest`,
  so the rule can be re-applied to saved results without recomputing PSFs.
  `s_pinholeSweep` reuses `results/sweep.mat` when the parameters match (`recompute = false`).
- **Plot bug.** `xticks` needs increasing values, and the vergence 1/dObj decreases, so the ticks
  are now sorted.
- **Dark figures.** MATLAB R2026b in batch mode used the dark theme, so figures exported with
  black axes. `pinhole.saveFigure` now sets `fig.Theme = 'light'`.
- **Colors.** The categorical colors follow a colorblind-validated fixed order
  (`pinhole.plotStyle`). Every series also has a distinct marker and a legend entry, so identity
  never depends on color alone. The 450/550/650 nm results use the palette's blue, green and red.

## 2026-12-01: Rendering checks

- **Bug: `ISO12233` MTF50 is quantized.** ISETCam reports `mtf50` on a fixed 0.2 cyc/mm grid
  (fine for sensors at hundreds of cyc/mm, too coarse for pinholes at ~2 cyc/mm). The crossing is
  now interpolated from the returned luminance MTF.
- **Bug: `ISO12233` does not correct for edge angle.** With the default slope of 1.33 (37°
  from vertical), the edge MTF50 came out 0.82× the PSF value at every diameter. Dividing by
  cos(edge angle) makes slopes 1.33, 4 and 8 agree to 0.1% (2.535 cyc/mm). The render now uses
  slope 8 (about 7°, as ISO recommends) and applies the cos correction explicitly.
- **Cross-check result** (object at 1 m, white light): MTF50 from the PSF vs. from the slanted
  edge is 1.08/1.13, 2.48/2.53 and 0.99/1.01 cyc/mm at D = 75, 225 and 675 µm. That is 2–5%
  agreement between two independent paths (direct PSF vs. `oiCompute` plus ISO 12233).
- **Pupil sampling in rendering.** At 12° FOV the 75 µm pinhole had only 25 pupil samples
  (warning). Widened to 16°.
- **Display image.** `hats.jpg` is posterized in the source, which showed as banding in the sharp
  rendering, so it was switched to `zebra.jpg`; the stripes also show resolution well. PSF panels
  use a 4096-sample grid for display only. With 48 pupil samples, the large pinhole's rings
  looked slightly square from the pixelated pinhole edge.
- **Tutorial** `fise_pinholeBestSize` runs a reduced single-wavelength sweep (25 diameters,
  3 distances) in about 1 minute, and agrees with the full sweep (228 vs 229 µm at ∞).

## Results

L = 50 mm. Diameters in µm. Theory columns for the broadband rows use 555 nm. The full table is in
`results/bestDiameters.csv`.

| Object | Spectrum | Best MTF50 | Best EE50 | Brightest point | 9.3.3 crossover | Rayleigh 1.9√(λL) | One Fresnel zone 2√(λLeff) |
|---|---|---|---|---|---|---|---|
| 0.1 m | 550 nm | 186.5 | 211.4 | 269.5 | 211.5 | 315.1 | 270.8 |
| 0.25 m | 550 nm | 209.1 | 232.5 | 301.7 | 236.5 | 315.1 | 302.8 |
| 0.5 m | 550 nm | 217.7 | 237.1 | 314.0 | 247.0 | 315.1 | 316.2 |
| 1 m | 550 nm | 223.0 | 252.0 | 322.4 | 252.8 | 315.1 | 323.7 |
| ∞ | 450 nm | 206.2 | 223.5 | 299.5 | 234.3 | 285.0 | 300.0 |
| ∞ | 550 nm | 229.1 | 253.7 | 330.3 | 259.0 | 315.1 | 331.7 |
| ∞ | 650 nm | 247.9 | 282.0 | 359.7 | 281.6 | 342.5 | 360.6 |
| ∞ | white (EE) | 231.2 | 253.7 | 331.5 | 260.2 | 316.5 | 333.2 |
| ∞ | tungsten | 232.8 | 253.9 | 334.1 | 260.2 | 316.5 | 333.2 |

**Findings**
1. **Best MTF50 ≈ 0.88 × the 9.3.3 crossover**, at every object distance (ratio 0.881–0.885).
   That is about **1.38√(λLeff)**, about 12% smaller than the blur-equality estimate.
2. **Best EE50 ≈ the crossover** (within 5%). The EE50 curve is less smooth than MTF50,
   and some best values do not grow monotonically with λ (for example, at 0.1 m: 203.5 µm at
   650 nm vs 211.4 µm at 550 nm). This supports MTF50 as the headline metric.
3. **Rayleigh's rule is essentially the "brightest point image" criterion.** The computed
   brightest-point optimum matches the one-Fresnel-zone formula 2√(λLeff) to within 1% at every
   distance and wavelength, which also independently validates the model. Rayleigh's 1.9 sits
   just below 2.0. It is about 38% larger than the MTF50 optimum.
4. **Object distance.** Everything scales with Leff = 1/(1/L + 1/dObj). Nearby objects need
   smaller pinholes (186 µm at 0.1 m vs 229 µm at ∞, for MTF50 at 550 nm). Rayleigh's rule, written
   with L, ignores this.
5. **Wavelength.** The best size scales as √λ (MTF50 at ∞: 206/229/248 µm at 450/550/650 nm;
   √(650/450) = 1.20, observed 1.20). White light (equal energy, photopic weighting) gives
   231 µm, within 1% of the 550 nm value. Tungsten (red-heavy) gives 233 µm, slightly larger.
   The broadband optimum is close to the 555 nm value because the photopic weighting is narrow
   and the optimum is broad.
6. **The images agree.** Pinholes three times too small and three times too large give similar
   MTF50 (about 1.0–1.1 cyc/mm vs 2.5 at the optimum), and the renderings look about equally blurred.

**Figures** (`figures/`)
- `pinhole-blur-theory.png`: the 9.3.3 crossover extended to finite object distances, with
  Rayleigh's rule.
- `pinhole-mtf50-vs-diameter.png`: MTF50 vs D at each object distance, with the best points,
  crossovers and Rayleigh. **Proposed main FISE figure.**
- `pinhole-best-vs-distance.png`: best D (MTF50, EE50, brightest point) vs object distance,
  against the theory curves.
- `pinhole-best-vs-wavelength.png`: √λ scaling, with white-light markers.
- `pinhole-render-psf-and-image.png`: PSFs and rendered images for too small, best and too large.
  **Proposed companion figure.**
- `pinhole-render-slanted-edge.png`: slanted-edge renderings used for the MTF cross-check.

## Open items

### Future work
- **Fresnel vs Fraunhofer (stretch a).** The wvf model is already the paraxial Fresnel PSF (see
  above). Still to do: compare it with the Fraunhofer-only model (Airy ⊗ geometric disk) to show
  how much the "simple model" misses, and check the paraxial approximation against a direct
  Rayleigh–Sommerfeld integral for small L/D.
- **Sensor (stretch b).** Add a sensor with pixel sizes from 1 to 4 µm and see how much the
  optics, rather than the pixels, limits the sensor response.
- **Vary L (optional).** Repeat the sweep at several L (e.g. 10, 50, 200 mm) to show the
  √(λL) scaling directly.
- **Pinhole shapes from animal eyes.** Model non-circular pinholes: vertical slits (cats, snakes),
  horizontal bars (goats, sheep), W- and U-shaped pupils (cuttlefish, octopus), crescent pupils
  (rays), and multiple pinholes. `pinhole.createWvf` already accepts an `Aperture` mask that is
  passed to `wvfCompute`, and `wvfAperture` makes polygons and rectangles. The radially averaged
  MTF should be replaced or supplemented by orientation-resolved MTFs. Recheck the 180° PSF
  rotation from ISETCam's phase sign convention.
- **Report two `ISO12233` issues to ISETCam** (with the user's approval): the fixed 0.2 cyc/mm
  MTF50 grid, and the missing edge-angle frequency correction (see Rendering checks).
- **Combined book figure.** If the FISE authors prefer one figure, merge the MTF50 curve and the
  three-pinhole renderings into a single panel figure in `fise_pinholeBestSize`.
- **More demonstration scenes.** Try more and more visually striking images and scenes, for
  example ISETCam's star pattern, zone plate, HDR point sources, natural images with fine texture,
  and a 3-D scene with objects at several depths to show that a pinhole has no focal plane.

### Questions to think about
- **Animal eyes.** Why are different animals' eyes and pupils tuned for different scenarios
  (predator vs prey, day vs night, aquatic vs terrestrial, horizon-scanning)? Why do pupils change
  size (light level, depth of field vs diffraction), and how does that trade-off relate to the
  best-pinhole analysis here? *Nautilus* has a true pinhole eye with no lens, which may make a
  good example.
- **Color and wavelength.** How should color and wavelength be treated, and how do they affect
  the results? The best size scales as √λ, so a pinhole cannot be optimal for every wavelength at
  once. Which weighting matters (photopic luminance, a sensor's spectral QE, a source spectrum)?
  Should sharpness be judged per color channel, on luminance, or in a perceptual metric?
- **Images.** Which scenes best show the effect to a reader of the book?
