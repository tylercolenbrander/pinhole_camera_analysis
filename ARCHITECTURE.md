# Architecture

How this project is put together, and why. It is kept true as the project
changes. The rules that apply to every task are in AGENTS.md.

## Current state

- The MATLAB/ISETCam analysis in `matlab/` (see WORKLOG.md), for circular and
  non-circular pinholes (built-in shapes, or a black-and-white image in `shapes/`),
  in air or in a medium of index n (water), and a photon-noise analysis of the
  pinhole eye of Nautilus (`s_nautilus.m`).
- A desktop app, the Pinhole Explorer: a `uifigure` window written in plain
  MATLAB code that runs inside the user's own MATLAB and calls
  `pinhole.api.*` directly.
- Tests in `matlab/tests/` (MATLAB unit tests, plus tests that drive the app
  without a person), and a manual, independent validation procedure
  (`docs/validation-procedure.md`, `validation/`).
- A Makefile through which everything runs, using the MATLAB installed on the
  host.
- The earlier web app (FastAPI, Docker) is kept on the `feature/web-app`
  branch and is not part of this design. See `docs/0002-matlab-desktop-app.md`.

## Stack

- MATLAB R2026b with the Image Processing Toolbox, installed on the host by
  the user. Nothing else from MathWorks.
- ISETCam at a pinned commit, checked out into `deps/isetcam/` by
  `make deps` (see *Dependencies*). ISETFise is optional: no code here
  calls it, and it is added to the path only when `ISETFISE_DIR` names it.
- The app uses MATLAB's own UI components (`uifigure`, `uigridlayout`,
  `uiaxes`, `uiprogressdlg`, `uialert`). It is written as code, not in App
  Designer, because App Designer saves a binary `.mlapp` file that git cannot
  diff or review.
- GNU Make and Git on the host. No Docker, Python or Node.

## Layout

```text
matlab/              all MATLAB code
  +pinhole/          the backend's physics, metrics, rendering, all in SI;
                     aperture.m (shapes) and makeScene.m (scenes) are the
                     extension points; pupilMTF.m (the MTF straight from the
                     shape, for pinholes too large for the wavefront grid),
                     photonLimit.m (finest grating above photon noise),
                     depthRadiance.m (daylight with depth),
                     pigmentAbsorbance.m and pigmentBandwidth.m (the visual
                     pigment template and its width), lampLit.m (a lamp-lit
                     luminance as the pigment absorbs it, from ISETCam lamp
                     spectra) and nautilus.m (the Nautilus eye's values, the one
                     place they live, each with a basis line: measured,
                     calculated, or estimate and how it was made)
  +pinhole/+api/     the backend boundary the app calls: display units in
                     (named, validated), converted to SI, plot-ready structs
                     out, no drawing (init, psfCase, sweepCase,
                     bestVsDistanceCase, theoryCurves, photonCase,
                     renderCase, bestTable; light is a helper they share)
  +pinhole/+api/private/  limits.m (every input's range or choices, the one
                     place they live), the validators mustBeWithin,
                     mustBeChoice, mustBeImageFile and mustBeMaskFile,
                     loadShape (shape choice and sampling check),
                     shapeDisplay, checkBroadband, theoryDisplay,
                     sweepMetrics (runs pinhole.sweep for the chosen
                     light; shared by both sweeps), nautilusDisplay
                     (pinhole.nautilus in display units: init's
                     info.nautilus and photonCase's defaults)
  +pinhole/+app/@Explorer/  the frontend, the Pinhole Explorer, a handle
                     class in a class folder: Explorer.m (properties, the
                     buttons, inputs, errors), buildControls.m, and one
                     build<Tab>Tab.m and draw<Result>.m per tab
  tests/             test_pinhole.m (physics), test_shapes.m (non-circular
                     pinholes), test_api.m (pinhole.api),
                     test_app.m (the window, hidden, driven from code),
                     test_app_gui.m (real clicks, tag GUI); runPinholeTests,
                     runPinholeLint and pinholeEnvironmentCheck, which the
                     Makefile calls; scratchFolder, a folder for files a
                     test writes, under .test_tmp/ (gitignored)
  s_*.m, fise_*.m    the analysis scripts; s_explorerScreenshots.m saves a
                     picture of each Explorer tab (make screenshots)
  pinholeParameters.m  the parameters of the s_pinhole* scripts, and the
                     shape from make figures SHAPE=/SHAPE_FILE=
  pinholeShapeCheck.m, pinholeShapeTemplate.m  make shape-check and
                     make shape-template
  startup_pinhole.m  puts ISETCam and matlab/ on the path, for this session
  pinholeExplorer.m  opens the app: runs startup_pinhole, then the window
validation/          independent reference for the manual validation
                     (base MATLAB only; never called by the app or +pinhole)
shapes/              pinhole shape images: template.png, example-keyhole.png,
                     and the team's own (committed)
docs/                decision records, and the validation procedure
deps/                third-party code fetched by make deps (gitignored)
figures/  results/   outputs of the analysis scripts (results/bestDiameters.csv
                     is shown by the app; other shapes add -<shape> to each
                     name), and the Explorer screenshots
Makefile  README.md  ARCHITECTURE.md  AGENTS.md  CLAUDE.md  WORKLOG.md
.gitignore  .gitattributes  .env.example
```

## The app

- `pinholeExplorer` (or `make app`) opens one window. Running it again brings
  the existing window to the front instead of opening a second one.
- `pinhole.app.Explorer` is a handle class. The constructor builds the layout;
  each control has one callback method; each callback reads the controls,
  passes their values unchanged to one `pinhole.api` function, and plots the
  returned fields unchanged. Callbacks do no arithmetic, not even unit
  scaling: axis labels come from the units in the returned field names.
  Formatting a returned number as text (`sprintf`) is drawing, not
  calculation.
- Every control's range and every list (sources, grid sizes, shapes, scenes)
  comes from `pinhole.api.init`, so the window holds no numbers of its own.
  The button methods (`computePsf`, `runSweep`, `runDistanceSweep`,
  `clearDistance`, `renderScene`, `chooseShapeFile`, `chooseImageFile`,
  `openInOiWindow`) are public, so tests can call them; each keeps its last
  result (`LastPsf`, …) and the last error message (`LastError`).
- The Best vs distance tab is the one place where the window keeps earlier
  results on screen: each run adds its shape's best-D curve, so shapes can
  be compared, until *Clear*. That is drawing only; every number on it is a
  field of some `pinhole.api.bestVsDistanceCase` result, unchanged. An error
  clears the whole tab, earlier curves included, so nothing stale stays
  beside the message. The x axis is the returned vergence 1/d, so an
  object at infinity sits at 0 on a linear axis.
- Reference lines (crossover, Rayleigh, best diameter) are named in legends,
  because `xline` labels do not render on log axes.
- Backend and frontend, in one MATLAB process:

  | | Backend: `+pinhole`, `+pinhole/+api` | Frontend: `+pinhole/+app` |
  |---|---|---|
  | Units | display units at the boundary, SI inside | whatever the api returned |
  | Validates input | yes (`arguments` blocks) | only what a control enforces |
  | Calculates | everything | nothing |
  | Draws | never | everything |
- Panels and the function each one calls:

  | Panel | Button / control | MATLAB |
  |---|---|---|
  | PSF and MTF | Compute PSF and theory | `pinhole.api.psfCase` |
  | Theory | the same button | `pinhole.api.theoryCurves` |
  | Sweep | Run sweep | `pinhole.api.sweepCase` |
  | Best vs distance | Run (Clear empties the tab) | `pinhole.api.bestVsDistanceCase` (a diameter sweep at each object distance, through `pinhole.sweep`) |
  | Light limit | Run (Use Nautilus values copies `init().nautilus` into the controls) | `pinhole.api.photonCase` (MTFs from `pinhole.pupilMTF`, then `pinhole.photonLimit` per light level) |
  | Render | Render scene (Choose image... picks the file for the "image-file" scene) | `pinhole.api.renderCase` |
  | Best diameters | shown at startup | `pinhole.api.bestTable` (reads `results/bestDiameters.csv`) |

- ISETCam starts once, when the window opens (`pinhole.api.init`), without
  its own windows or waitbars. A *Open in oiWindow* button hands the current
  optical image to ISETCam's own viewer.
- Long calls (a sweep) block MATLAB while they run. The window shows a
  `uiprogressdlg` and disables its buttons until the call returns. The work
  is not moved to a background pool, because ISETCam keeps session state that
  is not safe to share between workers.
- Errors: a callback catches the error, clears that panel's plot, and shows
  the message in a `uialert` (when the window is visible) and in the status
  line. Invalid input never reaches the physics, because the `arguments`
  blocks in `pinhole.api` reject it (`pinhole:api:outOfRange`,
  `:invalidChoice`, `:invalidInput`) with a message naming the input and its
  allowed range.
- Closing the window deletes the object; it leaves the path and the ISETCam
  session as they are, so the analysis scripts still run in the same MATLAB.

### Extending (v2)

- **Pinhole shape:** add a case to `insideShape` in
  `matlab/+pinhole/aperture.m` (a test of whether a point, in units of D, is
  open) and its name to `BUILT_IN`. The app's shape list comes from
  `pinhole.aperture("list")`, so it needs no change. Names have two forms:
  the lowercase identifier that inputs, `make figures SHAPE=` and output
  file names use ("slit-vertical"), and the label shown to people, first
  letter capital ("Slit-vertical", from `pinhole.aperture("labels")` and
  each shape's `description`). The Shape list shows the labels and passes
  the identifiers. Or draw a mask file (see
  *Pinhole shapes* below); that needs no code at all.
- **Scene:** add a case to `matlab/+pinhole/makeScene.m`; the app's list comes
  from `pinhole.makeScene("list")`.
- **A user's image** is the scene "image-file". The window only collects the
  path (a `uigetfile` dialog, or `chooseImageFile(path)` from code) and the
  row count, and passes both to `pinhole.api.renderCase` unchanged. The
  backend checks the file (`mustBeImageFile`: exists, allowed extension,
  readable, not CMYK; `pinhole:api:fileNotFound`, `:unsupportedFile`,
  `:unreadableImage`) and `makeScene` reads and resizes it. The allowed
  extensions and row counts live in `limits.m`. The path is kept for the
  session only, never saved to preferences.

### Pinhole shapes

- A shape lives in a square of side D and must fit inside the circle of
  diameter D that touches its edges: **D is the diameter of the enclosing
  circle** (user decision). ISETCam's `wvfComputePupilFunction` stretches the
  aperture matrix over the bounding square of its circular pupil and zeros
  everything outside the circle, so this matches what ISETCam can model.
- `pinhole.aperture` returns a struct: `mask` (logical, row 1 at the top,
  drawn as seen from behind the pinhole), `isetcamMask` (`[]` for the circle,
  so ISETCam's exact pupil and the published circle results are unchanged),
  `openFraction` and `minWidthFraction` (twice the largest inscribed radius of
  the narrowest opening, from `bwdist`). Built-in shapes are inside/outside
  formulas on a 1024 grid; a mask file is a black-and-white PNG/BMP/TIFF,
  square, 64-4096 px, thresholded at 50% (user decision: no gray levels).
- Physics that changes with the shape: `createWvf` sizes the PSF window from
  the diffraction of the narrowest opening (a slit spreads light across its
  width) and refuses a pupil wider than half the grid (`pinhole:createWvf:grid`;
  the circle too, since a large pinhole close to the image needs about
  4·D²/(λL) samples across it);
  `psfMetrics` uses the real open area for the gains, and reports MTF50 along
  the x and y frequency axes beside the orientation average; the sweep finds
  the best D for each. `renderScene` passes the mask to `oiCompute`
  (`'aperture'`), which hands it to `wvfCompute`.
- Orientation, tested: a hole drawn top-left moves the PSF, and a rendered
  point, right and down by s(1 + L/dObj), i.e. the blur is the shape turned
  180 degrees in the image, as the physics says. ISETCam's convention agreed;
  no flip was needed.
- The closed forms (Theory tab, 9.3.3 crossover, Rayleigh) are for circles;
  for other shapes they are shown as a reference for a circle of the same D.

### Water, and pinholes too large for the grid

- `MediumIndex` n fills the whole light path. In the Fresnel calculation this
  equals the vacuum one with the distances L/n and dObj/n, so `createWvf`
  builds the wvf that way and the PSF stays on the real image plane; the
  closed forms use λ/n. ISETCam's scene rendering sets the image size from
  the focal length, so `renderCase` accepts n = 1 only and says so.
- `pinhole.pupilMTF` computes the OTF as the autocorrelation of the pupil
  with its defocus phase, directly from the shape. At the low frequencies a
  photon-noise limit needs, the phase makes only a few cycles across the
  pinhole, so a coarse sampling is accurate for any size. It is a second way
  to compute an MTF: `test_pinhole` ties it to `createWvf` + `psfMetrics`
  where both work, and to the diffraction and geometric limits.
  `pinhole.api.photonCase` uses it for every diameter (not only the large
  ones), so its curves have no seam where one method hands over to the other.
- `photonLimit` stops the cutoff at the MTF's first null: past it, gratings
  are seen with reversed contrast (spurious resolution).
- Light is per nm at the pigment's peak (lit). `pinhole.pigmentBandwidth`
  (the Govardovskii et al. 2000 template) turns it into photons; for a lamp
  with spectral lines, `pinhole.lampLit` averages its photon radiance over
  the same template, so the two stay consistent.
- Validation: `pinhole.api` checks a shape file (`mustBeMaskFile`) and its
  sampling (`loadShape`: at least 4 pupil samples across the narrowest
  opening, `pinhole:api:shapeSampling`, naming the PupilSamples to use);
  `pinhole.aperture` checks the drawing (`pinhole:aperture:notSquare`,
  `:size`, `:noOpening`, `:outsideCircle`). `make shape-check` runs the same
  checks on a file from the terminal.

## Dependencies

- ISETCam is pinned by commit in the Makefile (`ISETCAM_COMMIT`, with
  `ISETCAM_URL`). `make deps` fetches exactly that commit, shallow (one
  commit, no history), into `deps/isetcam/`, and keeps its `.git` so the
  checkout can be verified. Run again, it only checks that the checkout is at
  the pin, and says how to update when it is not.
- `startup_pinhole` uses `ISETCAM_DIR` if it is set in MATLAB's environment
  (the Makefile exports it from `.env`), otherwise `deps/isetcam/`, found
  from the script's own location. It never reads `.env` itself, and there is
  no other fallback, so an unpinned copy is never picked up by accident.
- `make matlab-check` warns when the ISETCam in use is not at the pin (for
  example a personal clone named by `ISETCAM_DIR`).
- Not a git submodule: `git submodule init` writes to the repository's git
  configuration, every clone would need `--recurse-submodules`, and a
  submodule fetches ISETCam's full history by default.

## Testing

- `make test` runs `matlab -batch` with `runPinholeTests`, which runs every
  test in `matlab/tests/` except those tagged `GUI`, and exits non-zero when
  any test fails.
- `test_pinhole.m` checks the physics against closed-form limits (Airy,
  geometric shadow, exact Fresnel on-axis irradiance) and grid convergence;
  water against λ/n; `pupilMTF` against the diffraction and geometric limits
  and against the wavefront MTF; `photonLimit` against a hand calculation;
  the pigment template's peak and width, and `lampLit` against an
  equal-energy lamp worked by hand.
- `test_shapes.m` checks non-circular pinholes against closed forms: a
  rectangle's MTF50 along x and y in the far field (w/(2 lambda L)) and with
  defocus (the separable defocused-slit OTF), its peak A/(lambda L)^2, the
  orientation of an off-center hole through both the PSF and `renderScene`,
  a disk drawn in a file against the built-in circle, and the file rules.
- `test_api.m` checks each `pinhole.api` function's output in display units
  against closed forms and published values (the 229 µm headline, the best
  diameters at 0.1 m, 0.25 m and infinity, the slanted-edge cross-check),
  so a wrong unit conversion fails, and checks
  that bad input is rejected with the right error identifier.
- `test_app.m` creates the Explorer with its window hidden (this works under
  `matlab -batch`), sets controls and calls the button methods, then checks
  that what is plotted is exactly the `pinhole.api` result for the same
  inputs. This catches wiring errors, and any arithmetic that crept into the
  frontend.
- Tests that need files (test images, broken files) write them with
  `scratchFolder` under `.test_tmp/` in the repository, never in MATLAB's
  `tempdir`, which is outside it.
- `test_app_gui.m` types and clicks in a visible window (`matlab.uitest`) and
  is tagged `GUI`. `make test-gui` runs it; `make verify` does not, because
  it opens windows on the desktop.
- Nothing tests how the window looks. `make screenshots` saves a picture of
  each tab for checking by eye.

## Makefile

`make help` (the default) lists every target in three groups. It needs a POSIX
shell (Git Bash on Windows) and GNU Make 3.81 or newer. The MATLAB executable
is `MATLAB` (default `matlab`, from the `PATH`), set in `.env` when MATLAB is
not on the `PATH`. `ISETCAM_DIR` in `.env` points at an existing ISETCam
checkout instead of `deps/isetcam`.

Everyday:

- `app`: open MATLAB with the Pinhole Explorer.
- `verify`: check that it all works (lint, then test).
- `clean`: return to the state of a fresh clone. Removes generated files
  (`results/sweep*.mat`, `.matlab_prefs/`, `.test_tmp/`) and keeps `.env`
  and `deps/`.

While developing:

- `test`: run the MATLAB tests (`TEST_NAME='test_api/*'` selects by name).
- `test-gui`: run the tests tagged `GUI` (opens windows on the desktop).
- `lint`: run `codeIssues` on `matlab/` and `validation/`; fail on any issue.
- `figures`: rerun the analysis scripts that write `figures/` and `results/`
  (`s_pinholeTheory`, `s_pinholeSweep`, `s_pinholeRender`, `s_nautilus`).
  `SHAPE=<name>` or `SHAPE_FILE=<file>` runs them for another pinhole shape
  (passed to MATLAB as the environment variables `PINHOLE_SHAPE` and
  `PINHOLE_SHAPE_FILE`, read by `pinholeParameters`); each output name then
  gets `-<shape>` added.
  `s_pinholeSweep` reuses `results/sweep.mat` when its parameters match;
  `make clean` first to recompute it (about 9 minutes). The parameters are
  in `matlab/pinholeParameters.m`, which checks the rules the scripts rely
  on; the README lists them.
- `nautilus`: rerun only `s_nautilus` (`figures/nautilus-*.png` and its
  printed checks; about 2 minutes). Its values are in `+pinhole/nautilus.m`.
- `shape-check`: check a shape image against the rules (`SHAPE_FILE=...`).
- `shape-template`: write `shapes/template.png` and an example shape.
- `screenshots`: save a picture of each Explorer tab in
  `figures/explorer-*.png` (opens a window for about two minutes).
- `reference`: run the independent reference checks in `validation/`, with
  only base MATLAB on the path.
- `push`: push the current branch to `origin`. Refuses `main` (which changes
  only through a pull request) and sets no upstream, so no git configuration
  is written.

Only when setting up or changing dependencies:

- `deps`: check out ISETCam at the commit pinned in the Makefile
  (`ISETCAM_COMMIT`) into `deps/isetcam/`, or check that the existing
  checkout is at that commit. Changing the pin is a commit of its own.
- `matlab-check`: print the MATLAB release and installed toolboxes, check
  them against the list above, and check that ISETCam loads.

Every MATLAB target except `app` runs `matlab -batch` with `MATLAB_PREFDIR`
set to `.matlab_prefs/` inside the repository, so batch runs never touch the
user's own MATLAB preferences; `app` opens the user's normal MATLAB desktop.
MATLAB text inside `-batch "..."` uses single quotes: escaped double quotes
do not survive the Windows MATLAB launcher.

## Departures from the standard template, and why

- **No container.** The app is a MATLAB window, and every user already has
  MATLAB (Stanford licenses). A container added a second MATLAB license per
  user, a fixed MAC address, a minute of startup, and a Python layer between
  the window and the physics. See `docs/0002-matlab-desktop-app.md`.
- **MATLAB on the host is a prerequisite** that the user installs, not this
  project. `make matlab-check` says when the release or toolboxes do not match.
- **No HTTP API.** The backend/frontend boundary is the `pinhole.api`
  package instead: same rule (the frontend computes nothing, unit conversion
  included), enforced by `arguments` blocks rather than request models.
- **`.gitattributes` forces LF line endings** for text files, so diffs are the
  same on Windows and macOS.
