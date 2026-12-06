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

**Animal eyes.** The same model, filled with seawater and limited by photon noise, asks how wide
the pupil of the pinhole eye of *Nautilus* should be at the light where it lives. See
[Nautilus: a pinhole eye in dim light](#nautilus-a-pinhole-eye-in-dim-light).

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

### Getting the tools, step by step

Skip any step whose check already works. The checks are typed in **Git Bash** on Windows (it
comes with Git, step 2) or in **Terminal** on macOS and Linux.

**1. MATLAB R2026b and the Image Processing Toolbox**

1. Get a license and the installer. Stanford users: [software.stanford.edu](https://software.stanford.edu),
   search for MATLAB, and follow the link to MathWorks. Everyone else:
   [mathworks.com/downloads](https://www.mathworks.com/downloads) with your own or your
   school's license.
2. Run the installer, sign in, and choose release **R2026b**.
3. On the product list, tick **MATLAB** and **Image Processing Toolbox**. Nothing else is needed.
4. Check: start MATLAB and type `ver` in its Command Window. The MATLAB line must end in
   `(R2026b)`, and `Image Processing Toolbox` must be in the list. If the toolbox is missing,
   rerun the installer (or use **Home > Add-Ons > Get Add-Ons**) and add it.

**2. Git**

- **Windows:** download **Git for Windows** from [git-scm.com/downloads/win](https://git-scm.com/downloads/win)
  and run it, keeping the default choices. It also installs **Git Bash**, the terminal every
  command in this README runs in (Start menu, "Git Bash").
- **macOS:** in Terminal, run `xcode-select --install` and accept. This installs the Xcode
  Command Line Tools, which include both Git and Make (so step 3 is done too).
- **Linux:** `sudo apt install git` (Ubuntu, Debian) or `sudo dnf install git` (Fedora).
- Check: `git --version` prints a version.

**3. GNU Make**

- **Windows** (the setup this project was tested on, GnuWin32 Make 3.81):
  1. Open [gnuwin32.sourceforge.net/packages/make.htm](https://gnuwin32.sourceforge.net/packages/make.htm)
     and download **Setup** for "Complete package, except sources".
  2. Run it with the default choices. It installs into `C:\Program Files (x86)\GnuWin32`.
  3. Add its `bin` folder to your `PATH`: press the Windows key, type **environment
     variables**, open **Edit environment variables for your account**, select **Path**, press
     **Edit**, then **New**, and enter `C:\Program Files (x86)\GnuWin32\bin`. Press **OK** twice.
  4. Close and reopen Git Bash so it sees the new `PATH`.

  Any other GNU Make on the `PATH` should also work (for example `winget install ezwinports.make`
  in PowerShell, which sets the `PATH` itself), but only GnuWin32 has been tested.
- **macOS:** done by `xcode-select --install` in step 2.
- **Linux:** `sudo apt install make` or `sudo dnf install make`.
- Check: `make --version` prints `GNU Make 3.81` or newer.

**4. This repository**

In Git Bash or Terminal, go to the folder where you keep projects and clone it:

```bash
cd ~/Documents     # or wherever you like
git clone https://github.com/tylercolenbrander/pinhole_camera_analysis.git
cd pinhole_camera_analysis
```

If the repository is private, GitHub asks you to sign in; ask its owner for access first. Then
continue with the quick start below: `make deps` fetches ISETCam, and `make matlab-check`
confirms that MATLAB, the toolbox and ISETCam are all found.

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
best diameter by MTF50 and EE50), the best diameter at each object distance, a scene rendered
through the pinhole (which can be opened in ISETCam's `oiWindow`), the finest grating an eye can
see above photon noise (**Light limit**, below), and the precomputed table of best diameters. A
broadband (white light) sweep takes a few minutes; MATLAB is busy until it finishes.

**Water.** *Medium index n* on the left fills the whole light path, object to image, with a medium
of that refractive index: 1 is air, about 1.34 seawater. The wavelength there is λ/n, so
diffraction shrinks by n and every √(λL) diameter by √n; the geometric shadow does not change.
The PSF, theory, sweep, best-vs-distance and light-limit tabs all take it. Rendering a scene
works in air only (n = 1) and says so.

**Best diameter against object distance, per shape.** For a fixed pinhole, the image only gets
blurrier as the object comes closer, so there is no single "best distance". What changes with
distance is the *best diameter*: it shrinks as the object comes closer. The **Best vs distance**
tab finds it:

1. On the left, set the image distance, light, shape and grid. (The left panel's object distance
   is not used here.)
2. On the tab, set the object distances (from, to, how many, log-spaced, and whether to add an
   object at infinity) and the diameters to try at each distance.
3. Press **Run**. The left plot shows the best D (highest MTF50) against 1/distance, so infinity
   sits at 0. The gray dotted line, "Circle, textbook estimate (shadow = Airy disk)", is the
   Section 9.3.3 crossover for a circle: the D at which the pinhole's geometric shadow equals the
   Airy disk. It is a reference, about 12% above the computed best D. The right plot shows MTF50
   against D at each distance.
4. To compare shapes, choose another shape and press **Run** again: each run adds its own curve
   to the left plot. **Clear** empties the tab.

The defaults (0.1-10 m in 5 steps plus infinity, 50-600 µm in 15 steps, 90 PSFs) take under a
minute with monochromatic light on a recent laptop. If a distance's best D is at an end of the diameter range,
that point is left out and the status line asks you to widen the range. At most 200 PSFs
(distances × diameters) are allowed per run, or 60 with broadband light.

![The Best vs distance tab: the circle and the vertical slit](figures/explorer-distance.png)

**Pinhole shapes.** The **Shape** list on the left has the circle, eight built-in shapes (square,
vertical slit, horizontal bar, crescent, U, W, two pinholes, and a 2:1 oval like the pupil of
*Nautilus*) and **mask-file**, a shape you draw
yourself (see [Your own pinhole shape](#your-own-pinhole-shape) below). Every tab works with any
shape. For a shape, **Diameter D** is the diameter of the circle that encloses it; the first tab
shows the shape inside that circle, its open area, and MTF50 along x and y as well as the
average. The Theory tab's formulas are for a circle, so for other shapes they are a reference for
a circle of the same D.

![The first tab for a vertical slit: PSF, MTF along x and y, the shape inside its circle](figures/explorer-shape.png)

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

**Large pinholes close to the image.** The PSF, sweep and best-vs-distance tabs compute the
pinhole's wavefront on a grid, which must hold about 4·D²/(λL) samples across the pinhole. A
pinhole of a few mm a few mm from the image (an animal eye) needs far more than the largest grid,
and the calculation stops with a message saying so instead of giving a wrong answer. The
**Light limit** tab computes the MTF a different way that works at any size.

## Nautilus: a pinhole eye in dim light

*Nautilus* has a lensless pinhole eye, open to the sea and filled with seawater, about 8.7 mm
deep. It opens its pupil from about 0.4 mm to 2.8 mm as the light fades. A wider pupil blurs the
image but catches more light; in dim light it is photon noise, not blur, that limits what the
eye can see. So the best pupil depends on the light.

**Model.** A receptor of diameter d behind the pinhole catches N = R·A·(πd²/4)/L²·Δt·η photons
in one integration time, from a scene of radiance R through a pinhole of open area A. A grating
of contrast C is seen while C·MTF_optics·MTF_receptor ≥ k/√N, k noise standard deviations
(Snyder 1977; Land & Nilsson, *Animal Eyes*). The finest such grating, up to the MTF's first
null, gives the minimum separable angle; the best pupil makes it smallest. The MTF is computed
straight from the pinhole's shape (`pinhole.pupilMTF`), which agrees with the wavefront model
where both work and, unlike it, works for pupils of millimeters. Light is in *lit*, log₁₀
photons m⁻² s⁻¹ sr⁻¹ nm⁻¹ (Nilsson & Smolka 2021): starlight about 9, sunlight about 18. Daylight
fades with depth by Beer-Lambert.

**Values** (`matlab/+pinhole/nautilus.m`). Each has a basis: *measured* (in Nautilus, or a
physical constant), *calculated* (from the values above it), or *estimate* (no Nautilus
measurement: a best guess, with how it was made). `s_nautilus` prints the same basis lines
before its results, and the app's **Use Nautilus values** tooltip lists the estimates.

| Value | Used | Basis | Source, or how it was estimated |
|---|---|---|---|
| Pupil to retina L | 8.7 mm | measured | Mean of four eyes, 8.0-9.1 mm (Muntz & Raj 1984) |
| Pupil diameter | 0.4-2.8 mm, typically about 1 mm | measured | Land; Muntz & Raj 1984, citing Hurley et al. 1978 |
| Medium | seawater, n = 1.34 | measured | Refractive index of seawater in the blue |
| Wavelength | 465 nm (its pigment's peak) | measured | Hara et al. 1995 |
| Receptor length | 360 µm | measured | Means of 345-375 µm on three retinas (Muntz & Raj 1984) |
| Rhabdom absorption coefficient | 0.005 /µm | **estimate** | The value for invertebrate rhabdoms in general (Warrant & Nilsson 1998); not measured in Nautilus |
| Transduction | 0.5 | **estimate** | The value usually assumed for invertebrates (Warrant 1999); locust measures about 0.6, and in dim light it may be near 1 |
| Efficiency | 0.42 | calculated | (1 − exp(−0.005/µm × 360 µm)) × 0.5; rests on the two estimates above |
| Receptor diameter d | 8.0 µm | calculated | The circle with each receptor's share of the retina at 19,767 per mm² (measured, Muntz & Raj 1984, Table 1); the receptors' microvilli interdigitate (Muntz & Wentworth 1987), so each collects from its whole share |
| Band absorbed | 98.7 nm | calculated | Width of the pigment's absorbance, Govardovskii et al. 2000 template (`pinhole.pigmentBandwidth`) |
| Integration time Δt | 50 ms | **estimate** | 1/(flicker fusion) for octopus in dim light: 1/(20 Hz) (Hamasaki 1968, as cited in Frontiers in Physiology 2019). A slow, cold-water Nautilus may integrate longer |
| Daylight just below the surface | 17.5 lit | **estimate** | Sunlit scenes on land are about 18 lit (Nilsson & Smolka 2021); half a log unit off for losses at the sea surface and a sideways line of sight |
| Water attenuation Kd | 0.025 /m | **estimate** | The middle of the clear open ocean, 0.017 (pure seawater) to 0.033 /m ("tenfold every 70 m"); Morel et al. 2007 measured 0.02-0.03 /m at 490 nm in the clearest ocean. No Coral Sea value |
| Daytime depths | 160-225 m (resting), 489-700 m (foraging) | measured | Tagged animals at Osprey Reef (Dunstan et al. 2011) |
| Measured acuity | 5.5-11.25° (one stripe) | measured | Optomotor drum: 11.25° stripes followed, 5.5° not (Muntz & Raj 1984) |
| Drum light | 17 cd/m² | measured | Muntz & Raj 1984 |
| Drum lamp spectrum | CIE F2 | **estimate** | The standard cool white fluorescent spectrum, for the "Sylvania F40 coolwhite" tubes they used; the tubes' own spectrum was not measured |

The estimates have no Nautilus measurement behind them. Most only scale the photon count, so an
error in one slides the results along the light axis: a factor of 2 in efficiency, integration
time or surface light is 0.3 lit. Kd matters most: across the clear open ocean (0.017-0.033 /m)
the light at 192 m ranges over 14.7-16.1 lit, and at 594 m over 9.0-13.1 lit.

**Results** (`make nautilus`; the numbers are in [WORKLOG.md](WORKLOG.md)):

- In bright light the best pupil is about 90-100 µm, the pure-optics optimum for this eye. It
  grows quickly as the light fades: over 1 mm by 12 lit for a full-contrast grating.
- At the resting depths (15.1-15.8 lit) the best pupil is about 0.09 mm for a full-contrast
  grating, or 0.16-0.32 mm for a natural one (C = 0.3, k = 2); Nautilus's smallest pupil is
  0.4 mm. At the foraging depths (9.9-12.2 lit) it is 1.3 mm or more, or nothing is visible at
  all.
- At the light of the acuity experiment (17 cd/m² under CIE F2 cool white fluorescent light, as
  the 465 nm pigment absorbs it: 14.5 lit, `pinhole.lampLit`) the model predicts 1.2° (0.4 mm
  pupil), 2.9° (1 mm, typical) and 7.7° (2.8 mm), or 4.6°, 4.0° and 8.7° with C = 0.3, k = 2.
  The measured range is 5.5-11.25°, and Muntz & Raj's geometric estimate for a 1 mm pupil is
  6.5°. The model is in range only for a wide pupil; at the typical pupil it is sharper than
  measured. Given the estimates this is a consistency check, not a test.
- Water hardly matters in dim light, where blur is geometric; it only shrinks the bright-light
  optimum by √1.34. A 2:1 oval needs to be somewhat larger than a circle.

![Best pupil against light, with the Nautilus pupil range and daytime depths](figures/nautilus-best-diameter.png)

**In the Explorer**, the **Light limit** tab does the same for any eye: press **Use Nautilus
values** (it sets the image distance, light, wavelength and medium on the left, and the receptor
and water on the tab), then **Run**. The left plot shows the minimum separable angle against
pupil diameter at each light level; the right plot shows the best pupil against light. Nautilus's
pupil range, measured acuity and daytime depths are shaded. Shape, image distance and the rest
come from the left panel, so other eyes and shapes can be tried. With the defaults (21 diameters,
12 light levels) a circle takes a few seconds; other shapes, which are averaged over 12
directions, take up to a minute.

![The Light limit tab with the Nautilus values](figures/explorer-light.png)

## Your own pinhole shape

A shape is a black-and-white image: **white is open** (light passes), black is the opaque sheet.
You draw it once, at any size, and the Explorer and the analysis scale it to whatever pinhole
size D you choose.

### The rules

| Rule | Why |
|---|---|
| **PNG** (or BMP or TIFF). Not JPEG. | JPEG compression puts gray speckle on the edges. Save HEIC or JPEG drawings as PNG first. |
| **Square**, 64 to 4096 pixels per side. 1024 is a good size. | The image's width is the pinhole size D. |
| **White = open, black = opaque.** Gray is rounded at 50%; a transparent pixel counts as black. | A pinhole is a hole in an opaque sheet; there is no partial transparency. |
| **Every white pixel inside the circle that touches the square's edges.** | That circle, of diameter D, is the most ISETCam can model; anything outside it would be cut off, so the file is refused instead. |
| **At least one opening.** Several separate openings are fine. | Several pinholes, or a shape with gaps, are allowed. |
| **The narrowest opening at least 4 samples wide** at your *Samples across pinhole* setting. | Otherwise its blur is not resolved. `make shape-check` tells you the setting you need. |
| **Drawn as seen from behind the pinhole**, standing at the film and looking out at the scene, top up. | The same view as the rendered image. In the image, the blur of a point is your shape turned 180°. |

### Step by step

1. **Get the template.** In Git Bash (Windows) or a terminal, in the repository folder, run
   `make shape-template`. It writes `shapes/template.png`: a black 1024 × 1024 square with the
   allowed circle and a center cross drawn in dark gray. Dark gray counts as black, so you can
   draw straight onto it. It also writes `shapes/example-keyhole.png`, a finished example.
2. **Draw the openings in white**, inside the gray circle, in any paint program (Paint, GIMP,
   Photoshop, Krita, or Inkscape exported to PNG). Use pure white for open areas. Smooth
   (anti-aliased) edges are fine: gray rounds to black or white at 50%. Draw it as you would see
   it from behind the pinhole, looking out at the scene.
3. **Save it as PNG** in the `shapes/` folder, with a short name without spaces or apostrophes,
   for example `shapes/cat-slit.png`. The name ends up in result file names.
4. **Check it:** `make shape-check SHAPE_FILE=shapes/cat-slit.png`. It applies the rules above and
   prints the open area, the narrowest opening, and the smallest *Samples across pinhole* it
   needs. If a rule is broken, it says which one and what to change; fix the drawing and run it
   again.
5. **Try it in the Explorer** (`make app`): set **Shape** to **mask-file**, press
   **Choose shape...**, pick your file, set **Diameter D** (the size of the enclosing circle) and,
   if the check asked for it, **Samples across pinhole**. Press **Compute PSF and theory**. The
   shape appears beside the metrics; check that it is the way up you meant. **Run sweep** finds
   the best D for your shape, and the Render tab shows a scene through it.
6. **Run the full analysis** for the shape: `make figures SHAPE_FILE=shapes/cat-slit.png` (about
   10 minutes). It writes the same figures and table as for the circle, with the file name
   added, for example `results/bestDiameters-cat-slit.csv` and
   `figures/pinhole-mtf50-vs-diameter-cat-slit.png`, plus
   `figures/pinhole-mtf50-xy-vs-diameter-cat-slit.png` (MTF50 along x and y). The circle's own
   results are never overwritten. For a built-in shape use its name: `make figures SHAPE=crescent`.
7. **Share it:** commit the PNG in `shapes/` on your branch and push it (`make push`). Teammates
   who pull the branch use the same path. If you change the drawing later, keep the name or
   rerun `make figures`: the sweep notices a changed drawing and recomputes.

**Drawing it in MATLAB instead**, for an exact geometric shape: build a logical image whose pixel
centers run from −0.5 to 0.5 (in units of D) and save it with `imwrite`, for example an
ellipse 0.9 D wide and 0.3 D tall:

```matlab
n = 1024;
[x, y] = meshgrid(((1:n) - (n+1)/2) / n);    % pixel centers in units of D; row 1 is the top
shape = (x / 0.45).^2 + (y / 0.15).^2 < 1;
imwrite(shape, 'shapes/ellipse.png');
```

**Choosing the size.** A thin feature needs more samples: an opening 1/20 of D wide needs
*Samples across pinhole* of at least 80, and larger values need a larger grid (*Grid samples per
side*). If the Explorer says the pinhole spans too much of the grid, choose the next grid size.
A render warns when the pinhole is wider than ISETCam's pupil grid (a large D with a coarse
scene); use a scene with more rows or a narrower field of view.

## Commands

`make help` lists them all.

| Command | What it does |
|---|---|
| `make app` | Open MATLAB with the Pinhole Explorer |
| `make verify` | Check that everything works: lint, then all tests (about 2 minutes) |
| `make test` | Run the tests; `make test TEST_NAME='test_api/*'` runs some of them |
| `make test-gui` | Tests that type and click in a visible window (not part of `verify`) |
| `make lint` | Report MATLAB code issues, changing nothing |
| `make figures` | Rerun the analysis scripts that write `figures/` and `results/` (about 11 minutes the first time); `SHAPE=crescent` or `SHAPE_FILE=shapes/my.png` for another shape |
| `make nautilus` | Rerun only the Nautilus analysis: `figures/nautilus-*.png` and the printed checks (about 2 minutes) |
| `make shape-template` | Write `shapes/template.png` to draw a shape on, and an example |
| `make shape-check SHAPE_FILE=...` | Check a shape image against the rules and describe it |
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
four analysis scripts in `matlab/`, one after another, in a MATLAB without a window:

| Script | Takes | Writes |
|---|---|---|
| `s_pinholeTheory.m` | seconds | `figures/pinhole-blur-theory.png` (circle formulas, the same for every shape) |
| `s_pinholeSweep.m` | about 9 minutes, or seconds when it can reuse its saved results | `results/sweep.mat` (not in git), `results/bestDiameters.csv`, `figures/pinhole-mtf50-vs-diameter.png`, `figures/pinhole-best-vs-distance.png`, `figures/pinhole-best-vs-wavelength.png` |
| `s_pinholeRender.m` | a minute or so | `figures/pinhole-render-psf-and-image.png`, `figures/pinhole-render-slanted-edge.png` |
| `s_nautilus.m` | about 2 minutes | `figures/nautilus-best-diameter.png`, `figures/nautilus-acuity-vs-diameter.png`, `figures/nautilus-best-diameter-variants.png`, and the printed checks (its own values, in `+pinhole/nautilus.m`; it ignores `SHAPE`) |

For another shape (`make figures SHAPE=crescent`, or `SHAPE_FILE=shapes/my.png`), each output
name gets the shape added (`results/bestDiameters-crescent.csv`, ...), the table gets two more
columns (best D for MTF50 along x and along y), and there is one more figure,
`figures/pinhole-mtf50-xy-vs-diameter-<shape>.png`.

The Explorer's **Best diameters** tab shows `results/bestDiameters.csv` (the circle), so this is
also how that table is recomputed.

**Steps**

1. Open Git Bash (Windows) or a terminal (macOS/Linux), and go to the repository folder, e.g.
   `cd ~/GitHub/pinhole_camera_analysis`.
2. If you have never run anything here: `make deps`, then `make matlab-check`.
3. To recompute everything from scratch, first run `make clean`. It deletes the saved sweeps
   (`results/sweep*.mat`). Without it, `s_pinholeSweep` reuses the saved sweep whenever the
   parameters and the shape are unchanged, and only redoes the quick last step. If you changed
   the parameters (below), you can skip this: the sweep notices and recomputes by itself.
4. Run `make figures` (add `SHAPE=...` or `SHAPE_FILE=...` for another shape) and wait. MATLAB
   prints its progress and the table of best diameters. The command ends with an error message
   if any script fails.
5. See what changed: `git status` lists the rewritten files, and opening the PNGs in `figures/`
   shows the new plots.
6. If the Explorer is open, close its window and open it again (`make app`, or `pinholeExplorer`
   in MATLAB). It reads the table only when it opens.

You can also run one script from a MATLAB session: `cd` into the repository's `matlab/` folder,
run `startup_pinhole`, then for example `s_pinholeSweep` (the circle; for a shape, run
`setenv('PINHOLE_SHAPE', 'crescent')` first, which lasts until MATLAB closes).

### Changing the sweep parameters

The first three scripts read their parameters from one file,
[matlab/pinholeParameters.m](matlab/pinholeParameters.m), in its `%% Parameters` section:

```matlab
p.L          = 0.050;                                       % pinhole-to-image distance (m)
p.sweepD     = logspace(log10(50e-6), log10(1500e-6), 40);  % sweep diameters (m): 50 um to 1.5 mm, 40 values
p.dObj       = [0.1 0.25 0.5 1 Inf];                        % object distances (m)
p.monoWaves  = [450 550 650];                               % single wavelengths (nm)
p.sources    = {'EE', 'tungsten'};                          % white-light spectra
p.theoryD    = logspace(log10(30e-6), log10(3e-3), 200);    % diameters for the formula curves (m)
p.theoryWave = 550;                                         % wavelength for the formula curves (nm)
p.renderDObj = 1;                                           % object distance for the renderings (m)
p.renderFov  = 16;                                          % field of view of the rendered scenes (degrees)
p.pupilSamples = 128;                                       % samples across the pinhole
```

Edit them in any editor (MATLAB's included), save, and run `make figures`. Everything is in SI
units (meters), except wavelengths in nm. The file checks these rules and stops with a message
if one is broken, because the figures and the other scripts rely on them:

- `monoWaves` must include **550**, and each value must be a multiple of 25 between 400 and 700
  (the sweep computes every wavelength on that grid and reports these ones).
- `sources` must start with `'EE'` (equal energy). Other entries can be any illuminant ISETCam
  knows, such as `'tungsten'` or `'D65'`.
- `dObj` can have at most **5** distances (the figures have five colors and markers).
  `renderDObj` must be one of them. `Inf` means an object at infinity.

And two to keep in mind:

- Keep the range of `sweepD` wide enough that the best diameter is inside it, not at an end; a
  best value at the edge of the range is reported as missing (NaN). Thin shapes often have their
  best D at larger values than the circle.
- Time grows with the number of values: roughly (number of `sweepD`) × (number of `dObj`) ×
  (13 wavelengths), so 80 diameters take about twice as long as 40.

The table records the `L` it was computed with (column `L_mm`), so the Explorer's Best diameters
tab always shows it.

**Before you commit new results:** `make verify` checks the circle's table against the published
numbers (the 229 µm headline at L = 50 mm, 550 nm, object at infinity), so changing `L` or that
row makes the test fail. To experiment without committing, put everything back afterwards with
`git restore figures results matlab/pinholeParameters.m`.

## Contents

| Path | Purpose |
|---|---|
| `matlab/pinholeExplorer.m` | Opens the Explorer |
| `matlab/+pinhole/+app/@Explorer/` | The Explorer window (draws only): one file for the class, one per tab's layout and drawing |
| `matlab/+pinhole/+api/` | The functions the window calls (`psfCase`, `theoryCurves`, `sweepCase`, `bestVsDistanceCase`, `photonCase`, `renderCase`, `bestTable`): inputs and outputs in display units, validated |
| `matlab/+pinhole/` | The physics: `createWvf`, `theory`, `psfMetrics`, `sweep`, `renderScene`, `aperture` (pinhole shapes), `makeScene` (scenes), `pupilMTF`, `photonLimit`, `depthRadiance`, `nautilus` (its values and sources), … |
| `matlab/fise_pinholeBestSize.m` | Tutorial for FISE 9.3.3 (about 1 minute) |
| `matlab/s_pinholeTheory.m`, `s_pinholeSweep.m`, `s_pinholeRender.m`, `s_nautilus.m` | The analysis scripts behind the figures |
| `matlab/pinholeParameters.m` | The parameters of those scripts, in one place |
| `matlab/pinholeShapeCheck.m`, `pinholeShapeTemplate.m` | `make shape-check` and `make shape-template` |
| `shapes/` | Pinhole shape images: the template, an example, and your own |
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
