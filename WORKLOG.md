# Worklog: Pinhole camera, what is the best pinhole size?

The entries below are a worklog written by Claude Code which records the actions that
it did and why, in order. This gives us a paper trail to look back on if we want to 
evaluate decision making at any step.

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

## 2026-12-01/02: Web app for teammates (branch `feature/web-app`)

*Superseded on 2026-12-02 by the MATLAB desktop app (next section). The web app is kept,
unmerged, on `feature/web-app`; this entry records what was built there.*

**Planning.** The user asked whether a web frontend could use the existing MATLAB code as its
backend, following the container standards in the new AGENTS.md and ARCHITECTURE.md. Three
options were weighed (decision record: `docs/0001-matlab-backend.md`): (A) full MATLAB in the
container, called from FastAPI through the MATLAB Engine for Python; (B) MATLAB Compiler plus the
free MATLAB Runtime; (C) a NumPy port. The user chose A: every teammate has a Stanford MATLAB
license, and the user does not have MATLAB Compiler. The user's answers:
- Licensing: Stanford license, no network license server or VPN.
- `make` is installed (it turned out to be GNU Make 3.81 from GnuWin32).
- v1 scope: one case with every parameter adjustable (diameter, L, object distance,
  wavelength or broadband light, shape, sampling), showing the PSF, metrics, theory curves, scene
  rendering and a small sweep. Code to be modular so pinhole shape and scene can be changed in v2.
- The MATLAB code may move into `matlab/`.
- Also asked: add given `.gitignore` entries; list what users must install in the README; a test
  procedure the user can run independently of the app and of this session; open items for
  testing/validation and for a later critical review; record this session in the worklog.

**Actions**
- Adopted the new AGENTS.md (container standards) and wrote ARCHITECTURE.md to describe what
  was built. Added the requested `.gitignore` lines, plus `license/*`, Python caches.
- Added `.gitattributes` forcing LF endings: this Windows checkout converts to CRLF, which
  breaks files mounted into a Linux container. (A repository file, not a git config change.)
- Moved the MATLAB code with `git mv` into `matlab/` (`+pinhole/`, `tests/`, the scripts,
  `startup_pinhole.m`). `figures/` and `results/` stay at the root; the scripts and
  `saveFigure` now resolve the repository root one level up.
- `startup_pinhole` finds ISETCam from `ISETCAM_DIR` (set in the container) or the sibling
  folder; ISETFise became optional because no `+pinhole` function uses it.
- MATLAB extension points: `pinhole.aperture` (shape registry; v1 "circle" returns `[]`, i.e.
  ISETCam's own circular pupil, so results are unchanged) and `pinhole.makeScene` (scene
  registry: slanted-edge, zebra, star-pattern). `createWvf` and `sweep` take `Shape=`.
  `renderScene` takes `Shape=` (circle only, because `oiCompute` rebuilds the pupil from the
  f-number) and now also returns its sampling warnings. `pinhole.edgeMTF50` was extracted from
  `s_pinholeRender`, which now uses it and `makeScene` (same numbers, one implementation).
- MATLAB API layer `pinhole.api.*` (`init`, `light`, `psfCase`, `sweepCase`, `theoryCurves`,
  `renderCase`): SI units in, plain structs out. Broadband light uses 400:25:700 nm and theory
  values at 555 nm, as in the results table.
- Two MATLAB tests added: `Shape="circle"` reproduces the default pupil exactly; `psfCase`
  returns the same metrics as calling the package directly. `runPinholeTests` summarizes
  `runtests` for the engine.
- Container (`docker/`): five stages (uv tools, Node tools, frontend, ISETCam at commit
  `111564f`, app). The app stage is `mathworks/matlab-deps:r2026b` with MATLAB + Image
  Processing Toolbox installed by `mpm`, Python 3.14 via uv, dependencies from `uv.lock`, the
  MATLAB Engine for Python from MATLAB's own `extern/engines/python` (R2026b supports Python
  3.10-3.14), Plotly from `package-lock.json`. The container runs as a user named `matlab` with
  the host's IDs and a fixed MAC address, so an individual license file can be activated for it.
- Makefile with the standard targets plus `license-check` and `reference`; compatible with
  GNU Make 3.81 and Git Bash (`MSYS_NO_PATHCONV`).
- Backend (`src/app/`): `models.py` (validated inputs, units in field names, NaN/Inf sent as
  `null`), `engine.py` (one shared MATLAB session started in the background, calls serialized,
  only `pinhole.api.*` callable), `pipeline.py` (one entry point per endpoint), `api.py`
  (routes; every error is one plain message). Page (`src/web/`): parameter panel; PSF/MTF;
  theory curves; sweep; rendering; precomputed table. It draws only and clears a panel when
  that panel shows an error.
- Tests (`tests/`): pure tests (models, engine helpers, routes with a fake session, the CSV
  table) and MATLAB tests that compare each pipeline with independent values: Airy EE50 (Bessel
  functions computed in the test from their integral), geometric shadow, the exact Fresnel
  on-axis gain, closed-form theory, the published best diameters (229.1 µm MTF50, 253.7 µm
  EE50, one Fresnel zone), the slanted-edge vs PSF MTF50, image width 2L·tan(fov/2), and the
  MATLAB unit tests. `tests/smoke.py` checks a real `/api/psf` result.
- Independent validation: `docs/validation-procedure.md` (five levels and a results sheet) and
  `validation/pinholeReference.m`, base MATLAB only: PSF by direct 1-D Fresnel–Hankel
  integration, MTF from the exact autocorrelation of the defocused circular pupil (reduced to a
  1-D integral), best diameters by `fminbnd`. It shares no code or numerical method with the app.
- README: what to install, license steps (`license/README.md`), quick start, commands.

**Decisions**
- Python never computes physics; unit conversion for display happens in `pipeline.py`
  (backend), never on the page.
- Input limits (API boundary): D 5–5000 µm, L 1–1000 mm, object 0.02 m–1e6 m or ∞, wavelength
  380–780 nm, grid 256–2048, 32–512 samples across the pinhole. Broadband runs are limited to a
  1024 grid (13 wavelengths in memory) and 21 sweep diameters (each is 13× slower).
- One MATLAB session for the app, so one long sweep blocks other requests (acceptable for v1;
  see open items).
- `results/bestDiameters.csv` is served as the precomputed table; the 9-minute full sweep stays
  a MATLAB script.
- The PSF display image is box-averaged to about 201 samples and cropped to ±1.5× the blur;
  metrics are always computed on the full-resolution PSF.

**Verification so far**
- `make lock`, `make build` and `make lint` succeed. 27 tests that need no MATLAB pass
  (`make test PYTEST_ARGS='-m "not matlab"'`). The best-table pipeline test was seen failing
  (stub raising `NotImplementedError`) before it passed.
- In the container: MATLAB R2026b starts and stops at the license check ("Unable to find a
  license"), login name is `matlab`, MAC is `02:42:ac:11:00:42`, `import matlab.engine` works.
  `make smoke` brings the app up, and `/api/health` reports the license error as one plain
  message.
- **Not yet verified** (needs the container license): every MATLAB test, `make smoke`,
  `make verify`, the page in a browser, `make reference`, and whether the Image Processing
  Toolbox is the only toolbox ISETCam needs on these code paths. The MATLAB pipeline tests have
  not yet been seen failing before passing.
- One host slip: a stray `python3` call (to probe for Python) hung on the Windows Store stub
  and was stopped; nothing was installed or written.

## 2026-12-02: From the web app to a MATLAB desktop app (branch `feature/matlab-app`)

**Question.** The user noticed that ISETCam and ISETFise build interactive windows inside
MATLAB, and asked whether that could replace the web app and its container.

**Options presented.**
1. A `uifigure` window written as plain MATLAB code, calling `pinhole.api.*` directly.
2. A Live Script with interactive controls.
3. ISETCam's own viewers (`sceneWindow`, `oiWindow`), as an addition to either.

Trade-off given: every teammate already has MATLAB, so the container, its second license
activation (fixed MAC address), the one-minute startup, and the whole Python/FastAPI/Plotly
layer can go. The cost is that a window is harder to test headlessly than an HTTP API.

**The user's decisions**
- Option 1. Written as code, not in App Designer, because `.mlapp` files are binary and git
  cannot diff them.
- Tests run on the host's MATLAB through the Makefile; no container.
- Keep `feature/web-app` as it is. Its uncommitted, unfinished work (a `matlab-login` target
  and related compose/engine changes) was discarded by the user.
- **All conversion and calculation stays in the backend.** My first draft put display-unit
  conversion in a small tested frontend helper (`pinhole.app.units`), to keep the
  `pinhole.api` functions taking SI units as before. The user rejected this. Now the
  `pinhole.api` functions take inputs in the units the window shows, with the unit in every
  name (`Diameter_um`), convert to SI themselves, and return plot-ready, unit-named fields. The
  window does no arithmetic at all.
- Record every session in this worklog, and point the open items at the MATLAB app instead of
  the web app.

**Actions**
- Drafted a new AGENTS.md and ARCHITECTURE.md for a host-MATLAB project (in the session
  scratchpad, for the user to edit before they enter the repository). Main changes: the host
  install rule names what is already installed (MATLAB R2026b, Image Processing Toolbox, Make,
  Git) and also bans toolboxes and add-ons; no `savepath` or edits to `startup.m`/preferences;
  `matlab` runs only in Makefile targets; MATLAB code never shells out; backend = `+pinhole`
  and `+pinhole/+api`, frontend = `+pinhole/+app`; MATLAB quality rules (help blocks,
  `arguments` blocks, error identifiers, `uialert`, `codeIssues`).
- Recommended how to get ISETCam (accepted into the drafts, awaiting the user's approval): a
  shallow checkout of the pinned commit `111564f` (the one the old Dockerfile used) into a
  gitignored `deps/isetcam/` by `make deps`, with the pin in the Makefile. `ISETCAM_DIR` can
  name another checkout, and `make matlab-check` warns when it is not at the pin. Rejected: a
  git submodule (`git submodule init` writes git configuration, which the standards forbid;
  every clone needs `--recurse-submodules`; full history by default), and relying on the
  user's own clone (not reproducible on another machine).
- Created `feature/matlab-app` from `main`. On `main` the MATLAB code is still at the
  repository root; the newer version (in `matlab/`, with `aperture.m`, `makeScene.m`,
  `edgeMTF50.m`, `+api/`, the MATLAB tests and `validation/`) exists only on
  `feature/web-app`. The plan is to bring that tree over without any Docker or Python files.
- Brought this worklog over from `feature/web-app`, so the web-app session stays on record.
- Read-only checks on the host: MATLAB R2026b is on the `PATH` in both Git Bash and PowerShell
  (`C:\Program Files\MATLAB\R2026b\bin\matlab.exe`). `../isetcam` is at exactly the pinned
  commit with no local changes; `../isetfise` exists.

**Plan approved** (with the AGENTS.md and ARCHITECTURE.md drafts), choosing option (a) for
ISETCam: `make deps` into `deps/isetcam/`. Since `deps/` is found from `startup_pinhole`'s own
location, MATLAB never reads `.env`; `ISETCAM_DIR` stays an optional override from the
environment (the Makefile exports it from `.env`). The `../isetcam` and `../isetfise` fallbacks
were removed; ISETFise is added only when `ISETFISE_DIR` is set.

**Implementation, so far**
- Brought the `matlab/` tree, `validation/`, `docs/validation-procedure.md`, `.gitattributes` and
  decision record 0001 over from `feature/web-app`; removed the old root copies.
- AGENTS.md and ARCHITECTURE.md from the drafts; `docs/0002-matlab-desktop-app.md`
  (supersedes 0001); `.env.example` (`MATLAB`, `ISETCAM_DIR`, `ISETFISE_DIR`, all optional);
  `.gitignore` adds `deps/` and `.env`.
- Makefile for host MATLAB (help, app, verify, clean, test, test-gui, lint, figures, reference,
  deps, matlab-check). Batch runs set `MATLAB_PREFDIR` to `.matlab_prefs/`. Helpers in
  `matlab/tests/`: `runPinholeTests` (excludes or selects the `GUI` tag, throws on failure),
  `runPinholeLint` (`codeIssues`), `pinholeEnvironmentCheck`.
- Quoting finding: escaped double quotes (`\"`) inside `matlab -batch "..."` do not survive
  the Windows MATLAB launcher ("String is not terminated properly"); the Makefile passes
  MATLAB text in single quotes instead.
- `make deps` fetched ISETCam `111564f` in 19 s (988 MB including its one-commit `.git`); run
  again, it only confirms the pin. `make matlab-check`: R2026b, Image Processing Toolbox
  licensed, ISETCam loads from `deps/isetcam`.
- **First run of the MATLAB tests ever:** `make test` passed all 10 tests in `test_pinhole.m`
  (they were never run in the web-app session, which lacked the container license). `make
  test` exits non-zero on failure (checked with a test name that matches nothing). `make lint`
  reports no issues (not yet checked that it catches a planted one).
- Wrote `matlab/tests/test_api.m` (12 tests: display-unit outputs checked against closed forms
  and published values, input rejection) and ran it against the old SI-struct API: all 12 fail,
  as they should, before the API is rewritten.

**Incident: four commits landed on local `main`.** Nine seconds after I created
`feature/matlab-app`, the user switched the checkout to `main` from their own window; I did not
re-check the branch before committing, so the first four commits of this session were made on
local `main`. Nothing was pushed (`origin/main` unchanged). With the user's approval the
branch labels were moved: `git branch -f feature/matlab-app main`, switch to it, then
`git branch -f main origin/main`. No commit was lost and no published history changed. From
now on every commit runs with a current-branch check in the same command.

**Implementation, continued (2026-12-03)**
- **`pinhole.api` in display units.** Every function takes name-value inputs named with their
  unit (`Diameter_um`, `ImageDistance_mm`, `ObjectDistance_m`, …), validates them, converts to
  SI, calls `+pinhole`, and returns unit-named, plot-ready fields (`ee50_um`, `psf.x_um`,
  `imageX_mm`, …). All ranges and choices live in one private `limits.m`; `pinhole.api.init`
  returns them so the window's controls use the same numbers. Errors carry
  `pinhole:api:outOfRange`, `:invalidChoice` or `:invalidInput` and name the input and its
  range. The Python pipeline's conversions and input limits moved here unchanged (same ranges
  as the web app's `models.py`). New: `bestTable` (reads `results/bestDiameters.csv`),
  `renderCase` returns image-plane axes and the ISETCam `oi` (for `oiWindow`).
- `test_api.m`: all 12 failed against the old API, all pass against the new one. A planted
  µm→mm bug in the crossover conversion failed 3 of them (then reverted).
- **The Pinhole Explorer** (`matlab/+pinhole/+app/Explorer.m`, `matlab/pinholeExplorer.m`): a
  `uifigure` written as code. Left panel: diameter, L, object at infinity / distance, light,
  wavelength, shape, grid, samples across the pinhole, **Compute PSF and theory**. Tabs: PSF
  and MTF (with metrics text), Theory, Sweep, Render (with *Open in oiWindow*), Best diameters.
  Every callback passes control values unchanged to one `pinhole.api` call and plots the
  returned fields unchanged; errors clear the panel and show a `uialert`.
- MATLAB syntax finding: `Name=Value` arguments cannot be followed by a `{:}` cell expansion
  in the same call; the window builds one argument cell instead.
- **Finding: a hidden `uifigure` works under `matlab -batch` on Windows**, so `test_app.m`
  (7 tests: every plot is exactly the `pinhole.api` result, controls use the backend's limits,
  errors clear the panel) is part of `make verify`. A planted `/1000` in the MTF plot failed it
  (then reverted). `test_app_gui.m` (3 tests, real typing and clicks, tag `GUI`) passes with
  `make test-gui`, which also works from `-batch` but opens windows, so it is not in `verify`.
- `make lint` reports no issues, and fails on a planted unused variable (probe file deleted).
- **Looked at the window** (`make screenshots`, which saves `figures/explorer-*.png`; Windows,
  MATLAB dark theme). Fixed what the pictures showed: `xline` labels do not render on log axes,
  so the reference lines are named in legends; "Scene width at the object: Inf m" now reads
  "Object at infinity"; the scene axes' toolbar covered its title. The defocus (needed by check
  1.7 of the validation procedure) was added to the metrics text. Not fixed: the best-diameter
  table pads numbers with zeros (`uitable` offers no format for table data).
- Numbers seen in the window: MTF50 2.568 cyc/mm and EE50 150.4 µm at 229 µm (∞, 550 nm); an
  11-diameter sweep finds best MTF50 228.6 µm (published 229.1); slanted-edge vs PSF MTF50
  2.594 vs 2.544 cyc/mm (2%).
- **`make reference` ran for the first time** (87 s): the self-check passes (numerical axial
  gain = closed form in every row). Spot comparison with the published table: best MTF50
  228.3/206.5/248.2/222.8/186.4 µm vs 229.1/206.2/247.9/223.0/186.5 (within 0.4%); best EE50
  247.9 vs 253.7 µm at ∞, 550 nm (2.3%, inside the 3% tolerance); MTF50 at 229 µm 2.5709 vs
  2.568 (0.1%). This is my spot check, not the user's run of the procedure.
- Docs: README rewritten for the host-MATLAB setup (what to install, `make deps`, how to check
  whether MATLAB is on the `PATH`, commands, screenshot); `docs/validation-procedure.md`
  rewritten for the window (Level 5 now tests the window's own behavior, e.g. a second
  `pinholeExplorer` reuses the window); ARCHITECTURE.md updated to what was built; help text
  in `aperture.m`, `makeScene.m` and `validation/` no longer mentions `models.py` or the web app.
- `make verify`: lint clean, 28 tests pass: `test_pinhole` 9 (its old struct-API test was
  replaced by `test_api`), `test_api` 12, `test_app` 7. `make test-gui`: 3 pass.

**Pushed.** At the user's request, added `make push` (pushes the current branch to `origin`;
refuses `main` and a detached HEAD; no `-u`, so no upstream is written to git configuration)
and pushed `feature/matlab-app` with it; no pull request opened. Slip: to confirm the push I
ran `git fetch origin feature/matlab-app` directly instead of through a Makefile target
(read-only, but against the rule that network commands run only in Makefile targets).

**Not verified**
- `make verify` from a fresh clone on another machine (only this one, with MATLAB already
  installed); macOS or Linux at all (the Makefile and `startup_pinhole` are written for both).
- The window in MATLAB's light theme, or at small screen sizes.
- `oiWindow` from the *Open in oiWindow* button (it is enabled after a render, but no test
  presses it: it opens an ISETCam window).
- A broadband sweep in the window (only the API's validation of its limits is tested).
- Whether the Image Processing Toolbox is the only toolbox needed on every code path (it is
  the only one installed here besides MATLAB, and everything ran).
- The full validation procedure, run by a person, with the results sheet filled in.

## 2026-12-03: A scene on the first tab (declined); your own image; rerunning the analysis

**Scene on the first tab: declined.** The user asked for a scene beside the PSF and MTF on
the first tab. I planned it (one more `renderCase` call per Compute, 2–6 s longer). The user
decided against it because of the extra time: scenes stay on the Render tab. Nothing changed.

**Your own image on the Render tab.**
- *Questions answered.* The zebra is ISETCam's sample `data/images/rgb/zebra.jpg`, resized
  to 384 rows and treated as an LCD display at 100 cd/m². "Recompute with make figures" meant
  the Makefile target that reruns the analysis scripts; the app's note didn't say where to run
  it.
- *User decisions:* the user chooses the image size (rows); the Best diameters note is reworded;
  a rejected HEIC/RAW file shows the message and suggests exporting as JPEG or PNG.
- *Built.*
  - New scene "image-file" in `pinhole.makeScene`, with `ImageFile` and `Rows`. Grayscale
    images become RGB, indexed images go through their color map, only the first frame is
    used, and alpha is ignored.
  - `pinhole.api.renderCase` gets `ImageFile` and `ImageRows` (choices 256/384/512/768, in
    `limits.m`, with the allowed extensions jpg/jpeg/png/tif/tiff/bmp/gif).
  - A new validator, `mustBeImageFile`, raises `pinhole:api:fileNotFound`,
    `:unsupportedFile` (wrong extension, or CMYK) and `:unreadableImage`, with an "export it
    as JPEG or PNG" hint. A missing file for "image-file" raises `:invalidInput`.
  - In the window: a **Choose image...** button (`uigetfile`, filtered from `limits`), a
    **Rows** drop-down, and the chosen path under the controls. Both controls are enabled
    only for "image-file". The path is passed unchanged and kept for the session only.
  - Best diameters note now reads "Precomputed by s_pinholeSweep ... To recompute, run
    make figures in a terminal in this repository's folder (see the README), then reopen the
    Explorer."
- *Tests, written first and seen failing* (the feature didn't exist):
  - `test_api`: an image-file render (rows, geometry in degrees → mm and m, description),
    and every rejection with its identifier and the JPEG/PNG hint.
  - `test_pinhole`: grayscale PNG (aspect ratio kept), indexed GIF (red stays red).
  - `test_app`: what the window plots is exactly the `renderCase` result; the message when
    no file is chosen.
  - `test_app_gui`: choosing "image-file" enables the two controls.
  - Test files are written by a new helper, `scratchFolder`, under `.test_tmp/` in the
    repository (gitignored, removed by `make clean`), because MATLAB's `tempdir` is outside
    the repository. MATLAB's `imwrite` can't write CMYK, so that test file is written with
    the `Tiff` class.

**README: rerunning the analysis.** The user asked for detailed steps for `make figures` and
how to change the sweep parameters. Added a section listing what each script writes and how
long it takes, step-by-step instructions (`make clean` to force a recompute; the sweep notices
changed parameters by itself; reopen the Explorer to see the new table), and the rules for
editing the `%% Parameters` block of `s_pinholeSweep.m`:
- `monoWaves` must include 550 and sit on the 400:25:700 grid.
- `sources` must start with `'EE'`.
- At most 5 object distances, including 1 m (for `s_pinholeRender`).
- Keep the best diameter inside the range of `D`.
- `L` is repeated in three scripts.
- `make verify` checks the published 229 µm row, so changing `L` fails that test.

**Verified:**
- `make verify`: lint clean, 33 tests pass.
- `make test-gui`: 4 tests pass.
- A planted bug (the chosen rows ignored) failed `test_api`; reverted.
- Screenshots refreshed; I looked at the Render and Best diameters tabs (Windows, dark
  theme).

Committed as `bd03847` and `97af3c9`. At the user's request, pushed with `make push`
(`15cf7a0..97af3c9`); no pull request opened.

**Not verified:**
- Picking a file through the real dialog.
- A real HEIC from a phone (the test uses a fake file with that extension).
- A large photo.
- A screenshot with a user image rendered.

## 2026-12-03/04: Pinhole shapes (branch `feature/pinhole-shapes`)

**Request.** The user asked to run the same analysis with shapes other than circular pinholes,
for the best format for uploading shapes and any restrictions, and for other open items that
fit the same update. Plan approved with these decisions:
- D is the diameter of the **enclosing circle**.
- Shapes are **black and white only** (no gray transparency).
- The suggested built-in shapes.
- Include the Explorer split and the shared parameter file.
- Work on a new branch, `feature/pinhole-shapes`, made from `feature/matlab-app`.

The user also asked for step-by-step README instructions for defining and uploading shape
files, and for a report on whether `renderScene` works with shapes.

**Format decision.**
- Built-in shapes are defined in code as inside/outside formulas: exact and reviewable.
- Custom shapes are a square black-and-white PNG (or BMP/TIFF) whose width is D. This
  matches how ISETCam takes an aperture: `wvfComputePupilFunction` stretches the matrix over
  the bounding square of its circular pupil and zeros everything outside the circle.
- Rejected: polygon CSV/JSON (awkward for curved pupils), SVG (no parser in base MATLAB),
  JPEG (gray speckle at the edges).
- Rules, each enforced with an error that says what to fix:
  - square, 64 to 4096 px;
  - gray rounded at 50%, transparent counts as black;
  - every white pixel inside the D circle;
  - at least one opening;
  - narrowest opening at least 4 samples wide;
  - drawn as seen from behind the pinhole.

**What ISETCam does with a shape (findings).**
- `wvfCompute(..., 'aperture', mask)` works as described above.
- `oiCompute(wvf, scene, 'aperture', mask)` passes the mask to `opticsPSF`, which rebuilds the
  wvf and calls `wvfCompute` with it. So **rendering works for any shape** by passing the mask.
  `renderScene` no longer refuses shapes.
- Orientation, tested both in the PSF and through `renderScene`: a hole drawn top-left moves
  the blur right and down by s(1 + L/dObj). So the blur is the shape turned 180 degrees in the
  image, as the physics says. ISETCam's convention agreed and no flip was needed. This closes
  the open "recheck the 180 degree rotation" item.
- **Found a gap that also affects circles.** oiCompute sizes its pupil grid from the scene's
  pixels. A large pinhole with a coarse scene is wider than that grid, and ISETCam then
  squeezes the aperture into it (a 1.5 mm pinhole on a 129-pixel scene moved the blur about
  7 times too little). `renderScene` now warns when the pinhole is wider than the grid at the
  shortest wavelength (`pinhole:renderScene:gridSampling`); there was no such check before. At
  the defaults (16 degrees, 384-512 px) it fires above about 1 mm. In
  `make figures SHAPE=slit-vertical` the "too large" render (3 x 405 um) triggers it: that one
  panel is undersampled, and its edge MTF50 is 8% from the PSF value.
- A second finding while testing: the render pads the scene with its mean, and a shifted blur
  pulls that padding into one edge. This does not affect normal scenes, but it biased a
  whole-image centroid, so the test measures near the point.

**Built.**
- *Physics.*
  - `pinhole.aperture` returns a struct with `mask`, `isetcamMask` (`[]` for the circle, so the
    circle's results are unchanged), `openFraction` and `minWidthFraction`. Seven built-ins
    (square, slit-vertical, bar-horizontal, crescent, u-shape, w-shape, two-pinholes), plus
    mask-file.
  - `createWvf` sizes the PSF window from the narrowest opening, and refuses a pupil wider
    than half the grid.
  - `psfMetrics` uses the open area for the gains (it assumed pi D^2/4) and adds MTF50 along x
    and y.
  - The sweep finds the best D for each metric.
- *API.*
  - `ShapeFile` on `psfCase`, `sweepCase` and `renderCase`.
  - `mustBeMaskFile` and `loadShape`, with `pinhole:api:shapeSampling` naming the
    `PupilSamples` to use.
  - Results gain a `shape` struct ready to plot: image, enclosing circle, open area in um^2,
    equal-area diameter, narrowest opening.
- *Window.*
  - Split into a class folder (`@Explorer/`): `Explorer.m` plus `buildControls.m` and a
    build/draw file per tab.
  - **Choose shape...**, a shape preview, three MTF curves, the shape numbers in the metrics.
  - A note on the Theory tab that its formulas are for a circle of the same D.
  - Found and fixed a stale-plot bug I introduced (a hidden MTF50 line survived the next
    Compute), with a test that failed first.
- *Analysis.*
  - `matlab/pinholeParameters.m` holds the parameters of the three scripts (L had been set in
    all three) and checks their rules.
  - `make figures SHAPE=<name>` or `SHAPE_FILE=<file>`. Outputs get `-<shape>` added, and the
    circle's are never overwritten. Shape tables add the best D along x and y; there is one
    more figure (MTF50 along x and y).
  - The CSV records `L_mm`, so the Explorer's note no longer hard-codes L = 50 mm.
  - `make shape-template` writes `shapes/template.png` (guides in dark gray, which reads as
    black) and `shapes/example-keyhole.png`. `make shape-check SHAPE_FILE=...` checks a drawing.
- *Validation.* `validation/rectangleReference.m` (base MATLAB, separable defocused-slit OTF)
  and section C of `make reference`; Level 6 of the validation procedure.
- *Docs.* README sections "Pinhole shapes", "Your own pinhole shape" (rules table and seven
  steps) and the parameter file; ARCHITECTURE "Pinhole shapes"; a new screenshot,
  `figures/explorer-shape.png`.

**Tests, written first and seen failing** (all 8 of `test_shapes` before the physics existed;
4 new `test_api` tests; the stale-line test):
- Rectangle closed forms: MTF50 along x and y in the far field, the peak A/(lambda L)^2, and
  the defocused-slit OTF at three Fresnel numbers.
- The orientation through the PSF and through `renderScene`.
- A disk drawn in a file against the built-in circle.
- The file rules.

Planted bugs, all caught and reverted:
- gains with pi D^2/4 failed `test_shapes`;
- open area reported in mm^2 failed `test_api`.

**Verified.**
- `make verify`: lint clean, 51 tests passed;
  `make test-gui` 5 passed.
- The circle's analysis recomputed from scratch with the new code (the saved sweep predates
  the shape field, so it was not reused). `results/bestDiameters.csv` is identical apart from
  the new `L_mm` column.
- `make reference` section C:

  | D (um) | dObj | MTF50 x (cyc/mm) | MTF50 y (cyc/mm) |
  |---|---|---|---|
  | 40 | Inf | 0.1455 | 0.6980 |
  | 229 | Inf | 0.8322 | 2.7429 |
  | 500 | Inf | 1.7932 | 1.2908 |
  | 500 | 0.25 m | 1.7821 | 1.0712 |
  | 1000 | 1 m | 2.7367 | 0.6025 |

  `test_shapes` checks three of these against the window's numbers (4%).
- `make figures SHAPE=slit-vertical` (9 min) wrote `results/bestDiameters-slit-vertical.csv`
  and six figures.
- I looked at the screenshots (Windows, dark theme).

**First result for the vertical slit** (0.2 D x 0.96 D, L = 50 mm, 550 nm, object at infinity):
- The best enclosing D by average MTF50 is 413 um.
- By direction, the best D is 996 um along x and 204 um along y. That is an opening 199 um
  wide and 196 um tall.
- So in each direction the slit is sharpest when its extent there is about 200 um, a little
  below the circle's 229 um. Not yet compared with a 1-D closed-form estimate.

**Not verified.**
- Picking a shape file through the real dialog (the tests pass the path).
- The other built-in shapes through `make figures`.
- A shape drawn in a paint program by a person.
- The light theme, and macOS/Linux.
- Level 6 of the validation procedure run by a person.

**Later the same session.**
- Added the open item "Check the render pupil-grid problem" (user to check).
- Pushed `feature/pinhole-shapes` and `feature/matlab-app` with `make push` (user approved).
  `make push` pushes the checked-out branch, so I switched to `feature/matlab-app` for the
  push and back.
- README: new "Getting the tools, step by step" under "What you need on your computer":
  MATLAB and the toolbox, Git, GNU Make and cloning, for Windows, macOS and Linux. The
  Windows Make steps follow this host's setup (GnuWin32 Make 3.81 in
  `C:\Program Files (x86)\GnuWin32\bin`, Git for Windows 2.55). Not verified: the
  download pages and installer screens as of today, the winget alternative, and the macOS
  and Linux steps. Nothing was installed on this host.

## 2026-12-04/05: Best diameter against object distance (branch `feature/distance-sweep`)

**Request.** The user asked for a sweep in the app that keeps every other parameter fixed and
sweeps the object distance, to find the optimal distance for different pinhole shapes.

**Discussion before any change.**
- I pointed out that with D and L fixed, the image only gets blurrier as the object comes
  closer: the geometric blur D(1 + L/dObj) and the defocus term both grow. So image-space
  sharpness is best at infinity, the end of any range, and a literal sweep finds no optimum.
- I first suggested object-space resolution (image blur divided by the magnification L/dObj)
  as a metric with a real optimum. The user asked what that means ("doesn't the object stay
  constant?"). Explained: the object is the same, but its image shrinks as it moves away,
  so the same blur on the sensor covers more of the object. **Correction of my own
  suggestion:** working it through, object-space blur (about D + D dObj/L + 2.44 lambda
  dObj/D) only grows with distance, so it has no interior optimum either; it is best as
  close as possible. Neither measure gives an "optimal distance" at fixed D.
- Where a real optimum exists: the **best D for each object distance** (it shrinks as the
  object comes closer, roughly sqrt(lambda Leff)), and it differs by shape.
- Options offered: (1) best D against object distance, per shape; (2) metrics against
  distance at fixed D; (3) both. **User chose option 1.**
- Plan approved with: a new tab "Best vs distance"; each run adds its shape's best-D curve
  to the plot until **Clear** is pressed (overlay, to compare shapes); defaults 0.1-10 m in
  5 distances plus infinity, 50-600 um in 15 diameters, mono 550 nm; a cap on total PSFs,
  smaller for broadband light.

**Actions.**
- Created branch `feature/distance-sweep` from `main` (`main` was clean at 3ac5e5f).
- *Tests first.*
  - `test_api`: 4 tests for the new function, run before it existed (all 4 failed).
    - It reproduces the published best D at 0.1 m, 0.25 m and infinity
      (`results/bestDiameters.csv`).
    - Its closed forms are right in µm.
    - Each distance's row equals `sweepCase` at that distance.
    - A range that misses the optimum gives NaN plus advice.
    - Bad input and too many PSFs are rejected with error identifiers.
  - `test_app`: the plot equals the api result, the shape overlay works, Clear works, and an
    error clears the tab. Limits checks for the new controls.
  - `test_app_gui`: clicking Clear.
  - My first versions had two mistakes, both fixed: a name=value call mixed with a cell
    expansion (a MATLAB syntax error), and an expected label "circle" (the description is
    "Circle").
- *Backend.*
  - `pinhole.api.bestVsDistanceCase` calls `pinhole.sweep` with a vector of distances, the
    same code the scripts use. No new physics.
  - The mono/broadband dispatch that `sweepCase` had is now the private helper
    `sweepMetrics`, shared by both functions, so there is no copy.
  - `limits.m` gains `NDistances` (2-10) and caps on distances x diameters: 200 PSFs mono,
    60 broadband.
  - Infinite range ends are refused (`pinhole:api:outOfRange`) in favor of
    `IncludeInfinity`.
  - The function returns `bestAtEdge` and a ready-to-show `message`, so the window does no
    counting of its own.
- *Unit check (AGENTS.md).* Planted a bug, best D reported in mm instead of µm. The published
  values test failed (0.1865 against 186.5); reverted.
- *Window.*
  - A new tab, **Best vs distance**, between Sweep and Render (`buildDistanceTab.m`,
    `drawDistance.m`; `runDistanceSweep` and `clearDistance` in `Explorer.m`).
  - Left plot: best D (MTF50) against 1/d, one curve per run, labeled by shape, plus the
    circle's crossover for the latest run.
  - Right plot: MTF50 against D at each distance, latest run only.
  - After looking at the first screenshot I changed two things: the black reference line was
    invisible in the dark theme (now gray), and the legend read "0.316228 m" and "Inf m" (now
    "0.316 m" and "infinity").
- *Docs.*
  - README: a "Best diameter against object distance" section with steps and a screenshot.
  - ARCHITECTURE: the api list, the private helpers, the panel table, the overlay rule, the
    tests.
  - `s_explorerScreenshots.m`: runs the new tab for the circle and the slit, and saves
    `figures/explorer-distance.png`.
- Commits on `feature/distance-sweep`: bc24e00 (worklog plan), d58f928 (backend), d55dc49
  (window), 98cdb5a (drawing fix and screenshots), then docs and this worklog.
- Pushed `feature/distance-sweep` to `origin` with `make push` (user asked, 2026-12-05).
  No pull request opened; the user handles those.
- The user asked what the lines in the best-D plot are and what "9.3.3" refers to.
  - Explained: the colored lines are the computed best D per shape; the gray dotted line is
    the FISE Section 9.3.3 crossover for a circle, where geometric blur D(1 + L/d) equals the
    Airy diameter 2.44 lambda L/D.
  - On the user's choice, its legend now reads "Circle, textbook estimate (shadow = Airy
    disk)" instead of "Circle: 9.3.3 crossover (550 nm)". The README step says what it is.
  - Only this tab changed. The Theory and Sweep tabs still say "9.3.3 crossover".
  - Checks: lint clean, and the 2 Best-vs-distance app tests pass (they find the line by its
    tag, not its label).
- `make screenshots` hung: nothing printed after more than 10 minutes. I stopped it. Two
  MATLAB processes remained, and I asked rather than kill them; the user closed their own
  MATLAB window, and afterwards none were left. The cause is unknown; possibly the user's open
  MATLAB window. The next run is below.
- **Shape names, standardized.** The user asked for all shape names in uppercase.
  - I asked what that meant. Decided: first letter capital ("Slit-vertical", matching the
    existing "Circle"), for **display names only**. Identifiers stay lowercase in inputs,
    `make figures SHAPE=` and file names, so nothing typed or saved breaks.
  - Plan approved. `pinhole.aperture` makes every built-in description its label through one
    helper (before: "Circle", but "slit-vertical" for the rest). `pinhole.aperture("labels")`
    and `pinhole.api.init().shapeLabels` list them.
  - The Shape dropdown shows the labels (Items) and passes the identifiers (ItemsData), so the
    window still sends `Shape="slit-vertical"` unchanged and formats nothing itself.
  - Tests updated: expected descriptions, the dropdown's items and values, and the labels from
    `init`.
  - `make test-gui` first failed, as expected: a real click chooses the text shown, so
    "mask-file" no longer matched. The test now chooses "Mask-file" and checks that the value
    is "mask-file".
  - ARCHITECTURE explains the two forms of a name.
  - Checks: `make verify` 57 passed; `make test-gui` 6 passed.
  - `make screenshots` reran without hanging (all 7 saved). I looked at
    `explorer-distance.png` and `explorer-shape.png` on Windows 11, dark theme. The dropdown,
    legend and titles say "Circle" and "Slit-vertical", and the reference line has its new
    label. These captures are 1280 px wide; the earlier ones were 1920. Probably the display
    scaling at capture time; not investigated.
  - Pushed with `make push` (user asked).
  - Not redone, at the user's choice: the analysis figures. The committed slit figures still
    say "slit-vertical" in their titles until `make figures SHAPE=slit-vertical` is rerun.

**Verified.**
- `make verify`: lint clean, 57 tests passed (51 before plus 4 `test_api` and 2 `test_app`).
- `make test-gui`: 6 passed.
- `make screenshots` (1 min 53 s, including two default best-vs-distance runs and the other
  tabs).
- I looked at `figures/explorer-distance.png` on Windows 11, dark theme.

**First result** (L = 50 mm, 550 nm, 50-600 µm in 15 steps, read from the screenshot).

| Shape | Best D at 0.1 m | Best D at infinity | Ratio |
|---|---|---|---|
| Circle | ~186 µm | ~229 µm | 0.81 |
| Vertical slit (enclosing D, average MTF50) | ~334 µm | ~405 µm | 0.82 |

- Both shrink by about the factor of the circle's closed form, sqrt(1/(1 + L/d)) = 0.82 at
  0.1 m.
- Not yet checked: whether that holds for the other shapes.

**Not verified.**
- The time of one default run on its own. The README says "under a minute", from the
  screenshot run.
- Broadband runs in the window.
- Other shapes than circle, square (tests) and slit (screenshot).
- The light theme, and macOS/Linux.
- Typing into the new fields with real clicks (the GUI test only presses Clear).

## 2026-12-05: Water and photon noise, for the eye of Nautilus (branch `feature/nautilus`)

**Request.** The user asked whether the angle of the incoming light on different pinhole shapes
is worth modeling, and what the model could say about animal eyes.
- Answered: in this paraxial model the angle changes nothing. What really changes off axis is
  foreshortening of the pupil, the wall thickness, and the shape of the retina.
- Proposed instead: water, photon noise, lens vs pinhole, off-axis performance, retinal
  sampling, slit pupils. The user chose water and photon noise for *Nautilus* first, with an app
  tab in the same round, after a literature search.

**C and k, explained on request.** C is the contrast of the grating, k the number of noise
standard deviations needed to see it. Only k/C matters, and it acts as a change of light:
halving C equals 2·log10(2) = 0.6 lit less light. Defaults C = 1, k = 1 (the textbook
"finest grating at all"); a realistic case C = 0.3, k = 2 is shown beside it.

**Literature values** (all in `+pinhole/nautilus.m`, with sources; user approved):
- L = 8.7 mm (8.0-9.1, four eyes) and rhabdom length 360 µm: Muntz & Raj 1984, J Exp Biol 109.
- Pupil 0.4-2.8 mm with light: Land. Oval, about 2:1 (Muntz & Raj's model pupils).
- Seawater n = 1.34. Rhodopsin peak 465 nm: Hara et al. 1995, Zool Sci 12.
- Absorption 0.005/µm: Warrant & Nilsson 1998, as cited. Absorbed fraction 0.84.
- Daytime depths 160-225 m (resting) and 489-700 m (foraging): Dunstan et al. 2011, PLoS ONE 6.
- Measured acuity 5.5-11.25° (optomotor drum, 17 cd/m²): Muntz & Raj 1984 (their own estimate
  about 6.5° for a 1 mm pupil).
- Provisional, no Nautilus measurement found: transduction 0.5 (efficiency 0.42), receptor
  diameter 5 µm, integration time 50 ms, band 100 nm, surface light 17.5 lit, Kd 0.025/m.
- Light in lit, log10 photons m⁻² s⁻¹ sr⁻¹ nm⁻¹ (Nilsson & Smolka 2021).

**Water.** `MediumIndex` n in `theory` (λ/n), `createWvf` (the vacuum calculation with L/n and
dObj/n, PSF on the real image plane), `sweep`, every `pinhole.api` case and the app.
`renderCase` refuses n ≠ 1: ISETCam sets the image size from the focal length, so the reduced
distances would give the wrong image size.

**Bug found in the water commit.** `psfCase` reused `n` for the grid size, overwriting the
medium index: in water the MTF was cropped at the wrong frequency and `mediumIndex` came back as
1024. Found by the existing `testPsfCaseDisplayAxes`; the water test now checks both, and failed
on the old code first. Fixed in its own commit.

**The grid limit (decision needed; user chose option 1 plus the guard).**
- The wavefront grid needs about 4·D²/(λL) samples across the pinhole. With Nautilus
  (L = 8.7 mm, λ/n ≈ 347 nm) a 2048 grid holds about 1.2 mm (circle), 0.9 mm (other shapes);
  the pupil goes to 2.8 mm.
- On `main`, a circle that did not fit was cut off by the grid edge silently. Analyses so far
  (L = 50 mm, D ≤ 1.5 mm) are inside the limit.
- Options offered: (1) compute the MTF directly from the pupil, (2) shadow MTF × diffraction
  MTF (approximate exactly where the optimum is), (3) cap D. The user chose (1) plus a guard.
- **Guard:** `createWvf` now refuses every shape, the circle included, whose pupil spans more
  than half the grid (`pinhole:createWvf:grid`), with a message saying what to change.
- **`pinhole.pupilMTF`:** the OTF as the autocorrelation of the pupil with its defocus phase,
  per direction, averaged over 12 directions (1 for the circle). At the frequencies a photon
  limit needs, the phase makes only a few cycles across the pinhole, so 256 samples are enough
  at any size. Checks: the diffraction MTF of a small pinhole (within 0.01), the shadow MTF
  |2J1(πBf)/(πBf)| of a 2.8 mm pinhole in water at infinity and at dObj = L (within 0.01),
  water = vacuum at λ/n, and the wavefront MTF along x and y for a circle and an oval at 150 and
  400 µm (within 0.02).
  - Not compared with psfMetrics' ring average: its first rings mix frequencies up to 1.4 times
    their label (the ring at df includes the diagonal samples at 1.41 df), so it reads 0.03-0.04
    low there. That is a property of psfMetrics, not changed here.
- **Departure from the plan, said here:** I proposed using `pupilMTF` only where the grid
  cannot hold the pupil. `photonCase` uses it for every diameter instead, so the curves have no
  seam where one method hands over to the other, right where the optimum is.
- Speed: x and y parts of the phase factor computed separately, 128 frequencies in
  photonCase (0.3% change in a cutoff against 256). A circle takes about 0.3 s per diameter,
  other shapes about 2 s.

**Photon limit.** `pinhole.photonLimit`: N = R·A·(πd²/4)/L²·Δt·η; cutoff where
MTF_optics·MTF_receptor = k/(C√N) (Snyder 1977; Land & Nilsson), minimum separable angle
1/(2·cutoff). Hand-calculation test against fzero.
- **First null (decision).** The first figures showed the cutoff jumping from one diameter to
  the next in bright light. A large pinhole's MTF has nulls; when the threshold is very low a
  null that does not quite reach it let the cutoff run on to a later lobe, which is spurious
  resolution (reversed contrast). The cutoff now stops at the first null (first local minimum
  of optics × receptor, refined where the flanks meet); `p.null` reports it. Test written first
  and seen failing. The curves are now smooth, and the bright-light best pupil of air and the
  oval no longer drifts up.

**Also added.** The "oval" shape (0.96 D × 0.48 D); `pinhole.depthRadiance` (Beer-Lambert in
lit); `pinhole.api.photonCase` (diameters × light levels in display units, best D per level,
depth bands); `init().nautilus`; `s_nautilus.m` and `make nautilus` (also in `make figures`);
the app's **Light limit** tab with **Use Nautilus values**; a GUI test that clicks that button.

**Results** (`make nautilus`, circle unless stated; C = 1, k = 1 unless stated).
- Bright light: best pupil 90-100 µm, the optics-only optimum for this eye. It grows fast as the
  light fades: about 2 mm at 12 lit.
- Resting depths 160-225 m (15.8-15.1 lit): best pupil 88-106 µm; 229-491 µm with C = 0.3,
  k = 2. Nautilus's smallest pupil is 400 µm.
- Foraging depths 489-700 m (12.2-9.9 lit): best pupil 1973 µm at 12.2 lit, and nothing visible
  at all at the deep end; with C = 0.3, k = 2 nothing is visible there.
- Acuity at the drum light (17 cd/m², converted roughly to 15.2 lit): 1.2° (0.4 mm pupil) to
  7.7° (2.8 mm); 2.5-8.4° with C = 0.3, k = 2. Measured: 5.5-11.25°. In range for a wide pupil.
  Not made a hard test: the light conversion is rough and six inputs are provisional.
- Sensitivity: a factor of 2 in efficiency, integration time, band or surface light is 0.30
  lit; in receptor diameter 0.60 lit plus a change of receptor blur. Kd dominates: ×2 moves the
  light at 192 m by 2.1 lit (best pupil 92 → 540 µm), at 594 m by 6.5 lit.
- Water vs air: the same best pupil in dim light (geometric blur); in bright light water's is
  smaller by about √1.34. The 2:1 oval's best long axis is larger than the circle's diameter.
- Reading: the model puts Nautilus's pupil range (0.4-2.8 mm) at about 12-13.5 lit for an ideal
  grating, or 13.5-15.5 lit for a natural one, near the light at its resting depths, while at the
  foraging depths even its widest pupil sees little. With six provisional values this is a
  direction, not a conclusion.

**Verified.**
- `make verify`: lint clean, 81 tests passed (57 on `main`). `make test-gui`: 7 passed.
- Every new `pinhole.api` and physics test was seen failing before the code that makes it pass.
- `make nautilus` runs in about 1 min 40 s; I looked at its three figures.
- `make screenshots`: I looked at the Light limit tab on Windows 11, MATLAB R2026b, dark theme,
  and fixed what I saw (a cut-off title, a squeezed legend, repeating colors, a truncated hint).

**Not verified.**
- The light theme, macOS/Linux, and other screen sizes.
- The Light limit tab with other shapes or a mask file in the window (only through tests).
- `make figures` as a whole (only `make nautilus` was run; the other scripts are unchanged
  apart from what they call, and the guard does not trigger at their sizes).
- The provisional values, and the lit value of the drum experiment.

## 2026-12-05: Three methods slides for a presentation

- Made a three-slide deck summarizing the methods, as a claude.ai Slides artifact (private, not
  in the repository): (1) the pinhole as wavefront optics, the Fresnel PSF and sampling, with
  `pinhole-blur-theory.png`; (2) the sweep, the three metrics, best-D fit and validation, with
  `pinhole-mtf50-vs-diameter.png` and the 229 µm headline; (3) water and photon noise for
  Nautilus, with `nautilus-best-diameter.png`. Each slide has speaker notes.
- Numbers come from this file's Results and the README; no code or figures changed.
- Not verified: the rendered layout of each slide (written to fit, not previewed).
- Simplified on request: a headline and two visuals per slide, a one-line caption each; detail
  moved to the speaker notes. Slide 1 got a drawn pinhole-geometry diagram, slide 2
  `pinhole-render-psf-and-image.png`, slide 3 `nautilus-acuity-vs-diameter.png`.
- 2026-12-06: restructured into 7 slides, retitled "Pinhole Camera Analysis". Methods (3): the
  optics model; a two-row flow diagram (scoring sharpness; the photon-noise light limit); the
  Pinhole Explorer app (`explorer-shape.png`, `explorer-render.png`). Results, circle (2): the
  MTF50 sweep; best D against distance and wavelength. Results, Nautilus (2): acuity against
  pupil with key numbers; best pupil against light and the water/air/oval variants.
- Slide 2 narrowed to the sharpness pipeline only (photon-noise row dropped), as five rows of
  step / equation / code: `pinhole.aperture`, `wvfCreate`/`wvfSet` with
  `wvfDefocusDioptersToMicrons`, `wvfCompute`/`wvfGet` (+ `ieReadSpectra` for white light),
  `pinhole.psfMetrics`, `pinhole.bestDiameter`. Code lines are simplified from `createWvf.m`,
  `broadbandPSF.m`, `psfMetrics.m` and `bestDiameter.m`.

## 2026-12-06: Nautilus values from the literature

- Searched for the six provisional values. Publisher sites block automated fetches; the user
  supplied Muntz & Raj 1984 (J Exp Biol 109:253) and Muntz & Wentworth 1987 (Biol Bull 173:387)
  as PDFs, kept out of the repository.
- **Receptor diameter: 5 µm (placeholder) → 8.03 µm, no longer provisional.** Muntz & Raj
  1984 Table 1: 19,767 receptors per mm² (12 places, 14,400-24,800, no trend). d is the circle
  of each receptor's share, 2/√(πρ); chosen by the user over the hexagonal spacing (7.6 µm)
  because neighbors' microvilli interdigitate (Muntz & Wentworth 1987, p. 389), so each
  receptor collects from its whole share.
- **Bandwidth: 100 nm → 98.7 nm, calculated, no longer provisional.** New
  `pinhole.pigmentAbsorbance` (Govardovskii et al. 2000 A1 template, alpha band) and
  `pinhole.pigmentBandwidth` (its integral).
- **Drum light: rough 15.2 lit → 14.51 lit.** The drum was lit by cool white fluorescent tubes
  (Muntz & Raj 1984, p. 255). New `pinhole.lampLit` scales an ISETCam lamp spectrum
  (`Fluorescent2`, CIE F2; its color temperature computes to 4188 K against F2's 4230 K) to the
  luminance and averages its photon radiance over the pigment template, which matches how
  `photonLimit` uses the bandwidth.
- `nautilus.m` also gains `typicalPupil` (1 mm, Muntz & Raj citing Hurley et al. 1978),
  `receptorDensity`, `drumLuminance` and `drumLamp`; notes for transduction (0.5, the usual
  invertebrate assumption, Warrant 1999 as cited) and Kd (clear open ocean 0.02-0.03 /m at
  490 nm, pure seawater about 0.016, Morel et al. 2007 BGD 4:2147 Fig. 1). Still provisional:
  transduction, integration time, surface light, Kd.
- `s_nautilus` prints the acuity at the typical 1 mm pupil and the Kd range 0.017-0.033 /m
  instead of a factor of 2.
- Results (`make nautilus`): resting depths 15.1-15.8 lit, best pupil 88-92 µm (C = 1, k = 1)
  or 157-317 µm (C = 0.3, k = 2); foraging depths 9.9-12.2 lit, 1.26 mm to nothing visible, or
  nothing visible. Drum acuity: 1.2° (0.4 mm), 2.9° (1 mm), 7.7° (2.8 mm); 4.6°, 4.0°, 8.7° with
  C = 0.3, k = 2; measured 5.5-11.25°. At the typical pupil the model is sharper than measured.
  Kd 0.017-0.033: light at 192 m 14.7-16.1 lit (best pupil 97-102 µm), at 594 m 9.0-13.1 lit
  (441 µm to nothing visible).
- Tests first: the pigment tests failed before the functions existed; the Nautilus value tests
  failed on the old values (receptor 5 vs 8.03, six provisional names vs four). The two
  `lampLit` tests were written before the function but not run until it existed.
- `make verify`: lint clean, 85 tests passed. Not run: `make test-gui`, `make screenshots`
  (the Light limit screenshot still shows the old 5 µm receptor), a full `make figures`.

## 2026-12-06: Nautilus estimates stated, with how they were made

- The user has no copy of Muntz 1987 or Hurley et al. 1978, and asked for best-guess values
  for the rest, each saying where it came from, whether it is an estimate and how it was made.
- `pinhole.nautilus` now has a `basis` line per value starting "measured:", "calculated:" or
  "estimate:"; `p.estimated` (was `p.provisional`) is built from those lines.
  `init().nautilus` carries `Basis` and `Estimated` (was `Provisional`); the app's tooltip and
  status line say "estimates"; `s_nautilus` prints every basis line before its results; the
  README table has a Basis column.
- Estimates and how they were made (values unchanged; the user kept 50 ms):
  - Transduction 0.5: the usual invertebrate assumption (Warrant 1999, as cited).
  - Integration time 50 ms: 1/(flicker fusion) of octopus in dim light, 1/(20 Hz) (Hamasaki
    1968, as cited in Frontiers in Physiology 2019); Nautilus may integrate longer.
  - Surface light 17.5 lit: sunlit land scenes about 18 lit (Nilsson & Smolka 2021), less half
    a log unit for the sea surface and a sideways line of sight.
  - Kd 0.025 /m: middle of clear open ocean, 0.017-0.033 /m (Morel et al. 2007).
  - Newly marked as estimates: the rhabdom absorption coefficient (an invertebrate value,
    Warrant & Nilsson 1998, not Nautilus) and the drum lamp spectrum (CIE F2 for the Sylvania
    tubes).
- Tests first: the new basis checks failed on the old code (no `basis`, no `Estimated`).
  `make verify`: lint clean, 85 tests passed. `make nautilus` output unchanged apart from the
  basis printout; figures unchanged. Not run: `make test-gui`, `make screenshots`; the
  tooltip text not looked at in the window.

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

### MATLAB app: next steps
- **Try the Explorer and review the branch.** `make app` on your machine; check the window in
  your theme and screen size; press *Open in oiWindow* after a render; run one broadband
  sweep. Then open the pull request for `feature/matlab-app` when satisfied. Also try
  `make verify` from a fresh clone (ideally on a teammate's machine, and on macOS).
- **More work on testing and validation (user priority).** Run
  `docs/validation-procedure.md` end to end (now written for the window) and keep the
  filled-in results sheet. Extend it:
  independent broadband check (CIE photopic curve from another source), an independent
  renderer check, a non-paraxial (Rayleigh–Sommerfeld) comparison, and a second person writing
  their own reference from the equations without reading the code. Consider adding the
  reference values to the automated tests once the reference is itself validated.
- **Critical review of the app.** A fresh, independent review of the whole branch (physics
  plumbing, unit conversion in `pinhole.api`, input validation, error handling, usability of
  the window, documentation), by a reviewer who did not build it.
- **Pinhole shapes: next steps** (shapes themselves done on `feature/pinhole-shapes`, see
  2026-12-03/04). Run Level 6 of the validation procedure by hand. Run `make figures` for the
  other built-in shapes and decide which belong in the FISE text. Show the shape tables in the
  Best diameters tab (it shows only the circle's). Consider MTF at more orientations than x and
  y (e.g. 45 degrees) for the crescent, U and W. A theory reference for rectangles (per-axis
  crossover sqrt(2 lambda Leff) for width and height) would give the slit and bar their own
  Theory tab curves.
- **Check the render pupil-grid problem (user to check).** ISETCam's `oiCompute` sizes its
  pupil grid from the scene (about 1.25 x the scene's columns). When the pinhole is wider
  than that grid at the shortest wavelength (D x scene width / (lambda_min x L) above the
  grid size), ISETCam squeezes the pinhole without saying so; in one test the blur moved
  about 7 times too little. This affects circles too, not only shapes. `renderScene` now
  warns (`pinhole:renderScene:gridSampling`); at the default settings that is renders above
  roughly D = 1 mm, including the slit's "too large" panel (edge MTF50 2.27 vs PSF 2.46
  cyc/mm). To check: render a large pinhole in the Render tab and confirm the warning
  appears; compare the edge MTF50 with the PSF tab's MTF50 at the same D; decide whether
  to fix it (a larger or padded scene, or building the OI from our own PSF) or keep the
  warning and limit D for renders.
- **v2: scene.** Add scenes in `pinhole.makeScene` (the window's list comes from
  `pinhole.makeScene("list")`): zone plate, HDR point sources, more natural images, a 3-D
  scene with objects at several depths. (The user's own image is done: scene "image-file".)
  Possible follow-ups: honor the EXIF rotation of phone photos; accept ISETCam
  multispectral scene files (`.mat`) for real radiance instead of display RGB.
- **Best vs distance: next steps** (tab built on `feature/distance-sweep`, see 2026-12-04/05).
  - Try it in the window with your shapes, and with broadband light.
  - Decide whether it should also plot the best D along x and y. They are returned already,
    and matter for the slit and bar.
  - Check whether every shape's best D shrinks by the circle's factor sqrt(1/(1 + L/d)).
  - Time one default run on its own.
- **Long computations.** A broadband sweep takes minutes and blocks MATLAB while it runs; the
  window shows a progress dialog. Consider making it cancelable (checked between diameters in
  `pinhole.sweep`) and caching results for inputs already computed.
- **Best-diameter table formatting.** The window's table pads values with zeros (168.6000);
  `uitable` has no number format for table data. If it matters, `pinhole.api.bestTable`
  could return the values as formatted text for display (backend formatting).
- **Render sampling for large pinholes.** `renderScene` now warns when the pinhole is wider than
  oiCompute's pupil grid at 400 nm (a gap that affected large circles too: at the default
  16 degrees and 384-512 pixels, D above roughly 1 mm). Consider choosing the scene's pixel count
  from D automatically instead of only warning.
- **Nautilus: next steps** (branch `feature/nautilus`, see 2026-12-05).
  - Replace the estimates with measurements: integration time, transduction, the rhabdom
    absorption coefficient, and the light at Osprey Reef depths (surface radiance, Kd). Likely sources not yet read:
    Muntz 1987, "Visual behaviour and visual sensitivity of Nautilus pompilius" (in Living
    Nautilus, Plenum) for absolute sensitivity; Hurley, Lange & Hartline 1978 (J Exp Zool
    205:37) for pupil size against light.
  - The acuity check stays a printout: at the typical 1 mm pupil the model (2.9-4.0°) is sharper
    than measured (5.5-11.25°). Decide whether that points to the provisional values, the
    optomotor test, or the model, before making it a test.
  - Rerun `make screenshots` so the Light limit picture shows the 8.03 µm receptor.
  - Decide whether D for the oval should be the long axis (now) or the area-equivalent
    diameter, and whether the slit's orientation matters for the gratings Nautilus needs.
  - Review the first-null rule for the cutoff with someone who knows the vision literature.
  - The Light limit tab takes up to a minute for non-circular shapes (12 directions); consider
    fewer directions or a cancel button.
  - Next animal-eye analyses from the same session: lens vs pinhole, off-axis performance,
    retinal sampling, slit pupils.
- **The web app, parked.** `feature/web-app` stays as it was left (unverified: the container
  license was never activated). Revisit it only if people without MATLAB need access.

### Future work
- **Fresnel vs Fraunhofer (stretch a).** The wvf model is already the paraxial Fresnel PSF (see
  above). Still to do: compare it with the Fraunhofer-only model (Airy ⊗ geometric disk) to show
  how much the "simple model" misses, and check the paraxial approximation against a direct
  Rayleigh–Sommerfeld integral for small L/D.
- **Sensor (stretch b).** Add a sensor with pixel sizes from 1 to 4 µm and see how much the
  optics, rather than the pixels, limits the sensor response.
- **Vary L (optional).** Repeat the sweep at several L (e.g. 10, 50, 200 mm) to show the
  √(λL) scaling directly.
- **Pinhole shapes from animal eyes.** Built-in now: vertical slit, horizontal bar, crescent,
  U, W, two pinholes, oval (and a square). Still to do: compare the best sizes across shapes in one
  figure, and relate each to the animal's eye (pupil dimensions from the literature).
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
  best-pinhole analysis here? *Nautilus* has a true pinhole eye with no lens: started on
  2026-12-05 (photon noise and water).
- **Color and wavelength.** How should color and wavelength be treated, and how do they affect
  the results? The best size scales as √λ, so a pinhole cannot be optimal for every wavelength at
  once. Which weighting matters (photopic luminance, a sensor's spectral QE, a source spectrum)?
  Should sharpness be judged per color channel, on luminance, or in a perceptual metric?
- **Images.** Which scenes best show the effect to a reader of the book?
