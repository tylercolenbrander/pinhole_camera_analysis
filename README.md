# Pinhole camera: what is the best pinhole size?

MATLAB analysis built on [ISETCam](https://github.com/ISET/isetcam), written as a figure and
tutorial for Section 9.3.3 of
[Foundations of Image Systems Engineering](https://wandell.github.io/FISE-git/) (FISE).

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

## Setup

- MATLAB (developed with R2026b), Image Processing Toolbox.
- Clone `isetcam` and `isetfise` next to this repository:

  ```
  GitHub/
    isetcam/
    isetfise/
    pinhole_camera_analysis/   <- this repo
  ```

- In MATLAB, from this folder, run `startup_pinhole`. It adds the three folders to the path for
  the current session only.

## Contents

| File | Purpose |
|---|---|
| `fise_pinholeBestSize.m` | Tutorial for FISE 9.3.3 (about 1 min) |
| `s_pinholeTheory.m` | Closed-form blur sizes: 9.3.3 crossover at finite distance, Rayleigh |
| `s_pinholeSweep.m` | Full sweep: diameter × object distance × wavelength / white light (about 9 min the first time) |
| `s_pinholeRender.m` | Renders scenes through too-small / best / too-large pinholes; slanted-edge MTF check |
| `+pinhole/` | Package: `createWvf`, `theory`, `psfMetrics`, `bestDiameter`, `findBest`, `sweep`, `broadbandPSF`, `renderScene`, plotting helpers |
| `tests/test_pinhole.m` | Unit tests (Airy, geometric and exact Fresnel limits) |
| `figures/` | Exported figures |
| `results/bestDiameters.csv` | Table of best diameters (`sweep.mat` is regenerated and git-ignored) |
| `WORKLOG.md` | Actions, decisions, results and open items |

Run the tests with:

```matlab
startup_pinhole; runtests('test_pinhole')
```

To run a script without the MATLAB desktop, keeping MATLAB preferences inside the repo:

```bash
export MATLAB_PREFDIR="$PWD/.matlab_prefs"
matlab -sd "$PWD" -batch "s_pinholeSweep"
```

## Starting code

`fise_diffraction` and `fise_oiAperture` (ISETFise), `t_opticsAiryDisk` (ISETCam).
