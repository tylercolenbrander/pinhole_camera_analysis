# Standards for this repository

These rules apply to every task. How the project is built is described in
ARCHITECTURE.md: read it before creating or moving files, adding a dependency,
or changing the Makefile, and keep it true when you change the design.

## Boundaries (these override everything else)

- NOTHING is installed on the host. The host already has what this project
  needs, installed by me: MATLAB with the toolboxes listed in ARCHITECTURE.md,
  GNU Make and Git. Do not install, upgrade or remove anything else: no MATLAB
  toolboxes, add-ons, File Exchange or Add-On Explorer packages, support
  packages, language runtimes or global configuration, by any means. If you
  believe an install is truly unavoidable, stop, explain why, and wait for my
  explicit approval of that specific install. Expect the answer to be no.
- Every change on the host happens inside this repository. Nothing is written
  outside this directory tree. In MATLAB that means: never call `savepath`,
  never edit `startup.m`, `pathdef.m` or the user's preferences folder, and
  change the path for the current session only. An agent's own memory or
  global instruction file is the only possible exception, and only when I
  have agreed.
- Third-party MATLAB code (ISETCam) is a source checkout inside the
  repository (`deps/`), fetched by `make deps` at the commit pinned in the
  Makefile, and gitignored. It is never edited. Changing the pin is a commit
  of its own, with the reason in its message.
- Powerful commands (`matlab`, `git clone`/`fetch`, `gh`, `curl`, `wget`, and
  their like) run only inside Makefile targets. Never run them as one-off
  commands, and never tuck them inside a longer command or script. Anything
  run more than once (testing, linting, regenerating figures, a data step)
  belongs in the Makefile; if a task needs a new command, add a target and
  say so.
- MATLAB code never shells out: no `system`, `!`, `dos`, `unix`, `web` or
  `java.lang.Runtime`.
- Secrets live in `.env`, which is gitignored; commit a `.env.example`.

## Git

- A new repository starts with one commit on `main`, made by me: at least a
  README. Branch from it.
- Work on your feature branch. Commit to it often, in small steps, each with a
  clear message. You may push it.
- `main` changes only through a pull request that I open, review and merge.
  Never open a pull request, and never commit to, merge into, or push to
  `main`.
- Merging into any branch other than your feature branch needs my explicit
  approval, every time. Approval for one merge is not approval for the next.
- Never force-push, rewrite published history, or change git configuration.

## Before you start

For any task that creates or changes more than one file, reply first with your
plan and the files you will touch, in under 40 lines, followed by your
assumptions and your questions. Wait for approval.

## Invariants (true after every change)

- The physics lives in one place: the `+pinhole` package. The analysis
  scripts, the tests and the app all call it; none of them carries its own
  copy of a calculation.
- The backend is `+pinhole` and its `pinhole.api` boundary; the frontend is
  the app (`+pinhole/+app`). All conversion and calculation happens in the
  backend. The app draws and handles interaction and computes nothing: no
  unit conversion, no rescaling, no fit, metric, filter or statistic. It
  passes control values to `pinhole.api` exactly as the user typed them and
  plots the numbers that come back exactly as they arrive.
- `pinhole.api.*` functions take inputs in the units the app shows, with the
  unit in every name (`Diameter_um`, `ImageDistance_mm`), validate them with an
  `arguments` block, convert to SI, call the physics, and return plain structs
  whose fields are ready to plot, again with the unit in every name. They
  never draw or open a window. The physics below them (`+pinhole`) works in SI
  only.
- The analysis scripts (`s_*.m`, `fise_*.m`) still run on their own and still
  produce the figures in `figures/`. The app is an addition to them, not a
  replacement.
- MATLAB code runs on the release and toolboxes listed in ARCHITECTURE.md and
  needs nothing else.

## Running anything

Through the Makefile, and nothing else. `make help` lists the targets;
`make verify` is the gate.

## Quality

Follow current best practice for code quality, structure and security, and say
in the plan where you depart from it and why. Code a stranger can read:

- Every public function and class has a MATLAB help block: an H1 line, the
  call syntax, inputs and outputs with their units, and a `See also` line.
- Inputs are validated with `arguments` blocks (types, sizes, ranges) at the
  `pinhole.api` boundary and in any public `+pinhole` function.
- Errors carry an identifier (`pinhole:<area>:<problem>`) and a message a user
  can act on. Errors are never swallowed: a `try/catch` in the app shows the
  message to the user (`uialert`) and leaves no stale plot on screen beside it.
- No `eval`, `evalin`, `assignin`, or `feval`/`str2func` on text the user
  typed. No global variables in our code.
- No secrets in code, logs or error messages.
- `make lint` (MATLAB's `codeIssues`) reports nothing, or each remaining
  warning is suppressed on its line with a comment saying why.
- Add a toolbox or third-party dependency only when it earns its place, and
  say why.

## Done means

- `make verify` is green from a fresh clone, on a host that has what the
  README lists.
- Each `pinhole.api` function has a test that fails when the result is wrong,
  including a wrong unit; show it failing once before you make it pass.
- The README is enough for a stranger, and ARCHITECTURE.md still describes the
  project.
- Say what you did not verify. Tests cannot see the app's layout, so say
  whether you looked at the window yourself, and on which platform.
