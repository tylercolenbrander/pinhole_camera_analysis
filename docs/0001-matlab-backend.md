# 0001: MATLAB computes, inside the container

**Date:** 2026-12-01. **Status:** accepted.

**Context.** The pinhole analysis is MATLAB code on ISETCam, written for the
FISE book. Teammates should be able to use it through a web page. The
standards (AGENTS.md, ARCHITECTURE.md) put everything in one container with a
Python/FastAPI backend.

**Options considered.**
- A. Full MATLAB in the image, called from FastAPI through the MATLAB Engine
  for Python. Each user needs a MATLAB license.
- B. MATLAB Compiler plus the free MATLAB Runtime. Needs a Compiler license
  and a licensed build step outside the container.
- C. Port the physics to NumPy. Two implementations that can drift apart.

**Decision.** A. All teammates have MATLAB licenses (Stanford), and the
MATLAB/ISETCam code stays the only implementation of the physics, the same
code that produces the book figures.

**Consequences.**
- The image is based on `mathworks/matlab-deps` with MATLAB and the Image
  Processing Toolbox installed by `mpm`, not on `python:3.14-slim`. Python
  3.14 is installed by uv.
- The MATLAB Engine for Python is installed from MATLAB's own copy
  (`extern/engines/python`), not from `uv.lock`, so that it always matches
  the installed MATLAB.
- Each user activates a license for the container (fixed MAC address, login
  name `matlab`) and puts the file in `license/`; see `license/README.md`.
  `make verify` therefore needs Docker, Make, git **and** that license file.
- One MATLAB session is shared by the app; calls are serialized, so one
  long sweep blocks other requests until it finishes.
- MATLAB starts in about a minute; the page shows its state from
  `/api/health`.
