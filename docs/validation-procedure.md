# Validation procedure for the Pinhole Explorer

A test procedure to run by hand, outside the app's own test suite, to decide
whether the numbers the app shows are right. It does not rely on anything the
app or its developers report about themselves: every expected value below is
either a closed form you can compute on a calculator, or comes from a
reference program that shares no code and no numerical method with the app.

Record each result in the **results sheet** at the end (copy it into a
spreadsheet or print it). Date it and note the commit you tested
(`git log -1 --oneline`).

## What you need

- The Pinhole Explorer open: `make app`, or `pinholeExplorer` in MATLAB from
  the `matlab/` folder.
- For Level 2, `make reference`, or any recent MATLAB release with no
  toolboxes.
- A calculator, or any tool you trust, for Level 1.
- About two hours for everything; Levels 1 and 4 alone take about 30 minutes.

All cases use **L = 50 mm** unless stated. Enter it in the left-hand panel.
"∞" means tick *Object at infinity*.

## How independent each level is

| Level | Compares the app with | Catches | Shares with the app |
|---|---|---|---|
| 1 | Closed-form formulas, by hand | Wrong units, inputs not reaching MATLAB, wrong theory | Nothing |
| 2 | `validation/pinholeReference.m`: direct Fresnel integral and exact OTF integral | Wrong PSF physics, sampling, metric definitions | Only the paraxial (Fresnel) model |
| 3 | The original MATLAB analysis scripts | Plumbing and unit errors between the window and the physics | The `+pinhole` code and ISETCam |
| 4 | Physical scaling laws | Errors that keep each number plausible but break the trend | Nothing |
| 5 | Expected error behavior | Bad inputs that are accepted, or errors that leave stale plots | Nothing |

Level 2 is the strongest check. For full independence, ask a colleague to
write their own version of `pinholeReference.m` from the two equations in
Level 2, without reading the app's code, and use their numbers instead.

## Level 1: closed forms by hand

Formulas (λ in m, L and dObj in m, D in m):

- Effective distance: Leff = 1 / (1/L + 1/dObj); Leff = L at infinity
- Geometric blur: D (1 + L/dObj)
- Airy diameter: 2.44 λ L / D
- Section 9.3.3 crossover: √(2.44 λ L / (1 + L/dObj))
- Rayleigh's rule: 1.9 √(λ L)
- One Fresnel zone (brightest point): 2 √(λ Leff)
- Fresnel number: (D/2)² / (λ Leff)
- Defocus: 1/L + 1/dObj diopters
- Exact on-axis gain: (Leff/L)² · 4 sin²(π (D/2)² / (2 λ Leff))

Steps: set the inputs, press **Compute PSF and theory**, and read the values
in the text beside the PSF and in the legend of the **Theory** tab. Compare with
your own calculation. The worked values below are for checking your
arithmetic.

| ID | Inputs | Quantity | Worked value |
|---|---|---|---|
| 1.1 | D 229 µm, ∞, 550 nm | crossover | 259.0 µm |
| 1.2 | same | Rayleigh | 315.1 µm |
| 1.3 | same | one Fresnel zone | 331.7 µm |
| 1.4 | same | Airy diameter | 293.0 µm |
| 1.5 | same | geometric blur | 229.0 µm |
| 1.6 | same | Fresnel number | 0.4767 |
| 1.7 | same | defocus | 20.00 D |
| 1.8 | D 229 µm, dObj 1 m, 550 nm | crossover | 252.8 µm |
| 1.9 | same | geometric blur | 240.45 µm |
| 1.10 | same | Leff | 47.62 mm |
| 1.11 | D 300 µm, dObj 0.25 m, 550 nm | one Fresnel zone | 302.8 µm |
| 1.12 | same | crossover | 236.5 µm |
| 1.13 | D 229 µm, ∞, 650 nm | crossover | 281.6 µm |

Tolerance: agreement to the digits shown (these are exact formulas).

## Level 2: independent numerical reference

`validation/pinholeReference.m` uses only base MATLAB: no ISETCam, nothing
from `matlab/+pinhole`, no FFTs and no sampling grid. It computes:

**PSF** by direct numerical Fresnel integration over the pinhole radius
a = D/2:

    I(r)/Iinc = | (2π/(λL)) ∫₀ᵃ exp(iπρ²/(λ Leff)) J₀(2πρr/(λL)) ρ dρ |²

from which it takes the on-axis gain I(0)/Iinc, the peak gain, and EE50 (the
diameter holding half the power; the total power is exactly Iinc·πa²).

**MTF** from the exact autocorrelation of the defocused circular pupil, at
pupil shift s = λLf:

    OTF(f) = (1/(πa²)) ∫ 2√(a² − (|u| + s/2)²) cos(2π s u/(λ Leff)) du,
             u from −(a − s/2) to (a − s/2);   MTF = |OTF|

MTF50 is where this first falls to 0.5. The best diameters come from
`fminbnd` (a continuous optimizer), not from a grid and a parabola as in the
app.

Steps:

1. Run `make reference`. It clears the MATLAB path first, then runs
   `run_independent_checks` in `validation/`. (By hand: open MATLAB, `cd`
   into `validation/`, run `restoredefaultpath`, then
   `run_independent_checks`.) The script stops if ISETCam or `+pinhole` is
   on the path. It takes 1–3 minutes.
2. Keep the printed tables A and B for the steps below.
3. Check the script's self-consistency first: in table A, `axial` (numerical)
   must match `axialExa` (closed form) to within 0.5%. If not, the reference
   itself is not converged and Level 2 cannot be used until that is fixed.
4. For each row of table A, enter the case in the Explorer (single
   wavelength, default grid) and record MTF50, EE50, on-axis gain and peak
   gain from the text beside the PSF.
5. For each row of table B, press **Run sweep** on the **Sweep** tab at that
   object distance and wavelength (e.g. 150–400 µm, 21 diameters) and record
   "Best MTF50" and "Best EE50" from the legends. Also compare with the
   **Best diameters** tab.

Tolerances (app vs reference):

| Quantity | Tolerance | Why not exact |
|---|---|---|
| MTF50 | 2% | The app bins a radially averaged MTF from a sampled PSF |
| EE50 | 3% | The app sums a sampled PSF on a square grid |
| On-axis gain, default grid | 10% | The hard pinhole edge is sampled; error falls as 1/samples (WORKLOG) |
| On-axis gain, grid 2048 and 512 samples across pinhole | 3% | Same, finer sampling |
| Best D (MTF50, EE50) | 3% | Sweep grid and parabola fit |

Cases where the on-axis gain is near zero (about two Fresnel zones open) are
deliberately avoided: there the relative error is meaningless.

## Level 3: the original MATLAB analysis

This checks that the Explorer shows what the MATLAB code computes, with no
unit or plumbing errors in between. It is not an independent check of the
physics, because the Explorer runs the same `+pinhole` code.

1. Run `make test`. All tests pass.
2. Run `make clean` (it deletes the cached `results/sweep.mat`), then
   `make figures` (about 9 minutes), and compare the new
   `results/bestDiameters.csv` with the committed one (`git diff results/`).
   Values may change only in the last digit.
3. In the Explorer, run a sweep at ∞, 550 nm, 50–1500 µm, 40 diameters: best
   MTF50 must equal the table's 229.1 µm within 1%.
4. Compare the table `make figures` printed for `s_pinholeRender` (MTF50 from
   the PSF vs from the slanted edge, at D = 75, 225 and 675 µm, object at
   1 m) with the Explorer's **Render** tab (scene "slanted-edge", 16°, same
   D and distance). Agreement within 2%.

## Level 4: physical scaling laws

Each check uses **Run sweep** on the **Sweep** tab (single wavelength unless
stated).

| ID | Check | Expected |
|---|---|---|
| 4.1 | Best MTF50 D at 650 nm ÷ at 450 nm (∞) | √(650/450) = 1.202, within 2% |
| 4.2 | Best MTF50 D at dObj 0.1 m ÷ at ∞ (550 nm) | √(Leff/L) = 0.816, within 2% |
| 4.3 | Best MTF50 D at L = 200 mm (∞, 550 nm; sweep 300–700 µm) | 2 × (value at 50 mm) ≈ 458 µm, within 3% |
| 4.4 | Best MTF50 D ÷ crossover, at any distance | 0.88 ± 0.01 (WORKLOG finding 1) |
| 4.5 | Brightest point (first max) ÷ one Fresnel zone | 1.00 ± 0.02 |
| 4.6 | PSF at D 1500 µm, dObj 0.1 m: EE50 ÷ geometric blur | 1/√2 = 0.707, within 5% |
| 4.7 | PSF image for the circle | Circularly symmetric; dark center ring pattern appears near D ≈ 469 µm (∞, 550 nm, two zones open: D = 2√(2λL)) |
| 4.8 | White light (EE) best MTF50 D ÷ 550 nm value (∞) | Within 2% (WORKLOG: 231 vs 229 µm) |
| 4.9 | Render, slanted edge: edge MTF50 ÷ PSF MTF50 | 1.00 ± 0.08 |
| 4.10 | Render at 3× and ⅓× the best D | Both visibly blurrier than at the best D |

Check 4.3 is a genuine prediction: no result at L = 200 mm has been
computed before.

## Level 5: inputs and errors

| ID | Action | Expected |
|---|---|---|
| 5.1 | Type diameter 0, or 10000 µm | The field refuses it and keeps the previous value (its range comes from the backend) |
| 5.2 | Sweep from 300 to 310 µm | Message "DiameterMax_um must be at least 1.2 times DiameterMin_um." |
| 5.3 | Broadband light with grid 2048, then Compute | Message about NPixels; no stale PSF beside it |
| 5.4 | Compute a valid case, then an invalid one | The old plots disappear when the error appears |
| 5.5 | Run `pinholeExplorer` again while the window is open | The same window comes to the front; no second window |
| 5.6 | Render the star pattern at 2° with D 60 µm | A sampling warning is shown under the image |
| 5.7 | In MATLAB: `pinhole.api.psfCase(Diameter_um=2)` | Error naming `Diameter_um` and its range 5–5000 |
| 5.8 | Render tab: scene "image-file", **Render scene** without choosing a file | Message "Choose an image file (ImageFile) ..." and no image |
| 5.9 | Choose a photo of your own (JPEG or PNG), rows 256, then 768, and render each | The picture appears blurred beside the sharp original; 768 rows takes visibly longer |
| 5.10 | Choose a file that is not a supported image (e.g. a `.heic`, or a text file renamed `.png`) | A message saying it is not supported or not readable, suggesting JPEG or PNG |

## Level 6: pinhole shapes

Non-circular pinholes have no closed form for the best size, but a rectangle
has exact MTFs, and simple drawings have predictable results.
`make reference` prints section C: MTF50 along x and y for the built-in
vertical slit (0.2 D wide, 0.96 D tall), from `validation/rectangleReference.m`
(base MATLAB; the defocused-slit OTF, which separates into x and y).

| ID | Action | Expected |
|---|---|---|
| 6.1 | Shape slit-vertical, 550 nm; for each row of section C set D and the object distance, Compute | MTF50 along x and along y match section C within 4%; open area = 0.192 D² |
| 6.2 | Shape circle, then the same D with a disk drawn in a file (`make shape-template`, fill the circle white, or any disk touching the edges) | MTF50 and peak gain agree within 3% |
| 6.3 | `make shape-check SHAPE_FILE=shapes/example-keyhole.png`, then use it in the Explorer at D 1000 µm, object at 0.1 m | The PSF looks like the keyhole turned 180° (round part at the bottom) |
| 6.4 | Draw one small hole in the top-left of the template; D 1500 µm, ∞; Compute | The PSF sits right of and below the center |
| 6.5 | Shape bar-horizontal, D 150 µm, ∞ | MTF50 along x is larger than along y (the long side diffracts least) |
| 6.6 | Try a JPEG, a non-square image, an all-black image, and one with white touching a corner | Each refused with a message saying what to fix |
| 6.7 | `make figures SHAPE=slit-vertical` | Writes `results/bestDiameters-slit-vertical.csv` and figures ending in `-slit-vertical`; the circle's files are unchanged (`git status`) |

## Results sheet

Tester: ____________  Date: __________  Commit: __________  MATLAB release (Level 2): ________

| ID | Expected (from table / script) | Tolerance | Explorer value | Pass? | Notes |
|---|---|---|---|---|---|
| 1.1 | 259.0 µm | exact | | | |
| 1.2 | 315.1 µm | exact | | | |
| 1.3 | 331.7 µm | exact | | | |
| 1.4 | 293.0 µm | exact | | | |
| 1.5 | 229.0 µm | exact | | | |
| 1.6 | 0.4767 | exact | | | |
| 1.7 | 20.00 D | exact | | | |
| 1.8 | 252.8 µm | exact | | | |
| 1.9 | 240.45 µm | exact | | | |
| 1.10 | 47.62 mm | exact | | | |
| 1.11 | 302.8 µm | exact | | | |
| 1.12 | 236.5 µm | exact | | | |
| 1.13 | 281.6 µm | exact | | | |
| 2.A.1 MTF50, 229 µm, ∞ | (script) | 2% | | | |
| 2.A.1 EE50 | (script) | 3% | | | |
| 2.A.1 on-axis gain | (script) | 10% | | | |
| 2.A.2 EE50, 30 µm, ∞ | (script, about 980 µm) | 3% | | | |
| 2.A.3 EE50, 1500 µm, 0.1 m | (script, about 1590 µm) | 3% | | | |
| 2.A.4 on-axis, 150 µm, 0.25 m, grid 2048/512 | (script, 0.393) | 3% | | | |
| 2.A.5 on-axis, 300 µm, 0.25 m, grid 2048/512 | (script, 2.776) | 3% | | | |
| 2.A.6 on-axis, 300 µm, ∞, grid 2048/512 | (script, 3.683) | 3% | | | |
| 2.A.7 MTF50, 229 µm, 1 m, 450 nm | (script) | 2% | | | |
| 2.A.8 MTF50, 229 µm, 1 m, 650 nm | (script) | 2% | | | |
| 2.B.1 best MTF50 D, ∞, 550 | (script) | 3% | | | |
| 2.B.1 best EE50 D, ∞, 550 | (script) | 3% | | | |
| 2.B.2 best MTF50 D, ∞, 450 | (script) | 3% | | | |
| 2.B.3 best MTF50 D, ∞, 650 | (script) | 3% | | | |
| 2.B.4 best MTF50 D, 1 m, 550 | (script) | 3% | | | |
| 2.B.5 best MTF50 D, 0.1 m, 550 | (script) | 3% | | | |
| 3.1 MATLAB unit tests | all pass | — | | | |
| 3.2 CSV regenerated | unchanged | last digit | | | |
| 3.3 Explorer sweep best MTF50 | 229.1 µm | 1% | | | |
| 3.4 render table | s_pinholeRender values | 2% | | | |
| 4.1 – 4.10 | see Level 4 | see Level 4 | | | |
| 6.1 slit MTF50 x / y (5 rows) | section C | 4% | | | |
| 6.2 disk file vs circle | built-in circle | 3% | | | |
| 6.3 – 6.7 | see Level 6 | see Level 6 | | | |
| 5.1 – 5.7 | see Level 5 | — | | | |

**Decision rule.** Any Level 1 or Level 2 failure means the app's numbers are
not trusted until it is explained. Record the explanation in WORKLOG.md. A
failure in the reference script's self-check (Level 2, step 3) is a problem
with the reference, not the app.

## What this procedure does not cover

- **Broadband weighting.** The white-light and tungsten results depend on the
  CIE photopic curve and illuminant spectra from ISETCam; Level 2 is
  single-wavelength only. An independent check would need those tables from
  another source (e.g. the CIE website).
- **Scene rendering physics.** `oiCompute` is ISETCam's; Levels 3 and 4.9
  check it against the PSF, not against an independent renderer.
- **The paraxial approximation itself.** Both the app and the reference are
  paraxial (Fresnel). A Rayleigh–Sommerfeld comparison is an open item.
