# Pinhole camera: what is the best pinhole size?

MATLAB analysis built on [ISETCam](https://github.com/ISET/isetcam), written as a figure and
tutorial for Section 9.3.3 of
[Foundations of Image Systems Engineering](https://wandell.github.io/FISE-git/) (FISE), with a
window inside MATLAB, the **Pinhole Explorer**, for exploring it interactively. MATLAB and
ISETCam do every calculation; the window only draws the results.

**Question.** What pinhole diameter gives the sharpest image, and how does the answer depend on
object distance and wavelength?

**Approach.** The pinhole is modeled with ISETCam's wavefront optics as an aperture of
diameter D, focal length L (the fixed pinhole-to-image distance), and (1/L + 1/dObj) diopters of
defocus. In the paraxial approximation this gives the Fresnel PSF of the pinhole, so the
geometric blur and the diffraction come out of one calculation. We sweep D at several object
distances and wavelengths, measure sharpness (MTF50, 50% encircled energy, on-axis brightness),
render test scenes, and compare the best D with the Section 9.3.3 crossover and with Lord
Rayleigh's rule d ≈ 1.9√(λL).

**Headline result** (L = 50 mm, 550 nm, object at ∞): the sharpest pinhole by MTF50 is
229 µm ≈ 1.38√(λL). That is about 12% smaller than the 9.3.3 crossover (259 µm) and 27% smaller
than Rayleigh's rule (315 µm). Rayleigh's rule turns out to be the "brightest point image"
criterion, which is one open Fresnel zone. See [WORKLOG.md](WORKLOG.md) for all results and
decisions.

![The Pinhole Explorer: PSF, MTF and sharpness metrics](figures/explorer-psf.png)

## What you need on your computer

| Needed | Why | Notes |
|---|---|---|
| **MATLAB R2026b** with the **Image Processing Toolbox** | Runs the analysis and the Explorer | Any license that covers both (e.g. Stanford's). No other toolbox. |
| **Git** | To clone this repository and fetch ISETCam | On Windows, Git for Windows, which includes **Git Bash**. |
| **GNU Make** (3.81 or newer) | Every command is a `make` target | macOS: in the Xcode Command Line Tools. Windows: any GNU Make on the `PATH` (e.g. GnuWin32); run it from Git Bash. |
| An internet connection, once | `make deps` downloads ISETCam (about 1 GB) | |

You do **not** need to install ISETCam yourself: `make deps` puts the exact version this project
was tested with into `deps/isetcam/` inside the repository. Nothing is installed anywhere else,
and your MATLAB path and preferences are never changed.

**Is MATLAB on your `PATH`?** In Git Bash, `command -v matlab` prints its location if it is. If
it prints nothing, copy `.env.example` to `.env` and set `MATLAB=` to the full path of
`matlab.exe` (for example `C:/Program Files/MATLAB/R2026b/bin/matlab.exe`).

## Quick start

From the repository folder, in Git Bash (Windows) or a terminal (macOS/Linux):

```bash
make deps            # once: ISETCam at the pinned commit into deps/isetcam
make matlab-check    # once: MATLAB release, toolbox and ISETCam all as expected
make app             # open MATLAB with the Pinhole Explorer
```

Or, in a MATLAB session you already have open: `cd` into this repository's `matlab/` folder and
run `pinholeExplorer`.

In the Explorer, set the pinhole on the left and press **Compute PSF and theory**. The tabs show
the PSF and MTF with their metrics, the closed-form blur curves, a sweep over diameters (with the
best diameter by MTF50 and EE50), a scene rendered through the pinhole (which can be opened in
ISETCam's `oiWindow`), and the precomputed table of best diameters. A broadband (white light)
sweep takes a few minutes; MATLAB is busy until it finishes.

**Your own image.** On the Render tab, choose the scene **image-file**, press **Choose image...**,
pick a file, choose how many rows to resize it to (more rows render more slowly), and press
**Render scene**. JPEG, PNG, TIFF, BMP and GIF work; HEIC (iPhone), camera RAW, SVG, PDF and CMYK
(print) TIFF do not, so export those as JPEG or PNG first. Things to know:

- The image's pixel values are treated as an LCD screen at 100 cd/m², the same as the built-in
  zebra (`deps/isetcam/data/images/rgb/zebra.jpg`, one of ISETCam's sample images). So the
  render shows "this picture on a screen, seen through the pinhole", not real-world light levels.
- Grayscale images become color, a GIF uses its color table, and only the first frame of a
  multi-frame file is used. Transparency is ignored.
- Phone photos can appear sideways: the rotation that phones store in the file is ignored.
- *Field of view* sets how wide the picture appears from the pinhole. A very small field of view
  can trigger the sampling warnings shown under the image.

## Commands

`make help` lists them all.

| Command | What it does |
|---|---|
| `make app` | Open MATLAB with the Pinhole Explorer |
| `make verify` | Check that everything works: lint, then all tests (about 2 minutes) |
| `make test` | Run the tests; `make test TEST_NAME='test_api/*'` runs some of them |
| `make test-gui` | Tests that type and click in a visible window (not part of `verify`) |
| `make lint` | Report MATLAB code issues, changing nothing |
| `make figures` | Rerun the analysis scripts that write `figures/` and `results/` (about 9 minutes the first time) |
| `make screenshots` | Save a picture of each Explorer tab in `figures/explorer-*.png` |
| `make reference` | Run the independent reference checks (see below) |
| `make push` | Push the current branch to GitHub (refuses `main`) |
| `make deps` | Fetch ISETCam at the pinned commit, or check the existing copy |
| `make matlab-check` | Check the MATLAB release, toolbox and ISETCam commit |
| `make clean` | Remove generated files (keeps `.env` and `deps/`) |

Batch commands keep MATLAB's preferences in `.matlab_prefs/` inside the repository, so they never
touch your own MATLAB settings.

**Using your own ISETCam clone instead of `deps/`:** set `ISETCAM_DIR=` in `.env`.
`make matlab-check` warns when it is not at the commit this project pins.

## Rerunning the analysis (`make figures`)

`make figures` is a command you type in a terminal, not something in the Explorer. It runs the
three analysis scripts in `matlab/`, one after another, in a MATLAB without a window:

| Script | Takes | Writes |
|---|---|---|
| `s_pinholeTheory.m` | seconds | `figures/pinhole-blur-theory.png` |
| `s_pinholeSweep.m` | about 9 minutes, or seconds when it can reuse its saved results | `results/sweep.mat` (not in git), `results/bestDiameters.csv`, `figures/pinhole-mtf50-vs-diameter.png`, `figures/pinhole-best-vs-distance.png`, `figures/pinhole-best-vs-wavelength.png` |
| `s_pinholeRender.m` | a minute or so | `figures/pinhole-render-psf-and-image.png`, `figures/pinhole-render-slanted-edge.png` |

The Explorer's **Best diameters** tab shows `results/bestDiameters.csv`, so this is also how
that table is recomputed.

**Steps**

1. Open Git Bash (Windows) or a terminal (macOS/Linux), and go to the repository folder, e.g.
   `cd ~/GitHub/pinhole_camera_analysis`.
2. If you have never run anything here: `make deps`, then `make matlab-check`.
3. To recompute everything from scratch, first run `make clean`. It deletes `results/sweep.mat`,
   the saved sweep. Without it, `s_pinholeSweep` reuses that file whenever its parameters are
   unchanged and only redoes the quick last step. If you changed the parameters (below), you
   can skip this: the sweep notices and recomputes by itself.
4. Run `make figures` and wait. MATLAB prints its progress and the table of best diameters. The
   command ends with an error message if any script fails.
5. See what changed: `git status` lists the rewritten files, and opening the PNGs in `figures/`
   shows the new plots.
6. If the Explorer is open, close its window and open it again (`make app`, or `pinholeExplorer`
   in MATLAB). It reads the table only when it opens.

You can also run one script from a MATLAB session: `cd` into the repository's `matlab/` folder,
run `startup_pinhole`, then for example `s_pinholeSweep`.

### Changing the sweep parameters

The parameters are plain MATLAB variables in the `%% Parameters` block near the top of
[matlab/s_pinholeSweep.m](matlab/s_pinholeSweep.m):

```matlab
L    = 0.050;                                       % pinhole-to-image distance (m)
D    = logspace(log10(50e-6), log10(1500e-6), 40);  % pinhole diameters (m): 50 µm to 1.5 mm, 40 values
dObj = [0.1 0.25 0.5 1 Inf];                        % object distances (m)
monoWaves = [450 550 650];                          % single wavelengths (nm)
sources   = {'EE', 'tungsten'};                     % white-light spectra
```

Edit them in any editor (MATLAB's included), save, and run `make figures`. Everything is in SI
units (meters), except wavelengths in nm. Rules, because the figures and the other scripts rely
on them:

- `monoWaves` must include **550**, and each value must be a multiple of 25 between 400 and 700
  (the sweep computes every wavelength on that grid and reports these ones).
- `sources` must start with `'EE'` (equal energy). Other entries can be any illuminant ISETCam
  knows, such as `'tungsten'` or `'D65'`.
- `dObj` can have at most **5** distances (the figures have five colors and markers), and must
  include **1** (m), which `s_pinholeRender` uses. `Inf` means an object at infinity.
- Keep the range of `D` wide enough that the best diameter is inside it, not at an end; a best
  value at the edge of the range is reported as missing (NaN).
- `L` is also set in `s_pinholeTheory.m` and `s_pinholeRender.m`; change it in all three to keep
  the figures consistent. The note above the Explorer's Best diameters table says L = 50 mm,
  so it would be out of date.
- Time grows with the number of values: roughly (number of `D`) × (number of `dObj`) ×
  (13 wavelengths), so 80 diameters take about twice as long as 40.

**Before you commit new results:** `make verify` checks the table against the published numbers
(the 229 µm headline at L = 50 mm, 550 nm, object at infinity), so changing `L` or the 550 nm,
infinity row makes that test fail. To experiment without committing, put everything back
afterwards with `git restore figures results matlab/s_pinholeSweep.m`.

## Contents

| Path | Purpose |
|---|---|
| `matlab/pinholeExplorer.m` | Opens the Explorer |
| `matlab/+pinhole/+app/` | The Explorer window (draws only) |
| `matlab/+pinhole/+api/` | The functions the window calls: inputs and outputs in display units, validated |
| `matlab/+pinhole/` | The physics: `createWvf`, `theory`, `psfMetrics`, `sweep`, `renderScene`, `aperture` (pinhole shapes), `makeScene` (scenes), … |
| `matlab/fise_pinholeBestSize.m` | Tutorial for FISE 9.3.3 (about 1 minute) |
| `matlab/s_pinholeTheory.m`, `s_pinholeSweep.m`, `s_pinholeRender.m` | The analysis scripts behind the figures |
| `matlab/tests/` | Tests: physics, the API, and the Explorer |
| `validation/`, `docs/validation-procedure.md` | An independent check of the numbers, to run by hand |
| `figures/`, `results/bestDiameters.csv` | Figures and the best-diameter table |
| `docs/` | Decision records |
| `WORKLOG.md` | Actions, decisions, results and open items |
| `ARCHITECTURE.md`, `AGENTS.md` | How the project is built, and the rules for working on it |

## Checking the numbers yourself

[docs/validation-procedure.md](docs/validation-procedure.md) is a procedure you can run by hand
to decide whether the Explorer's numbers are right, without trusting its own tests: closed forms
you can check on a calculator, and a reference program (`make reference`) that uses only base
MATLAB, with no ISETCam and no code from this project.

## Starting code

`fise_diffraction` and `fise_oiAperture` (ISETFise), `t_opticsAiryDisk` (ISETCam).
