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
