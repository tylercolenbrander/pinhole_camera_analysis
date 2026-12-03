# 0002: A MATLAB desktop app instead of a web app

**Date:** 2026-12-02. **Status:** accepted. **Supersedes:** 0001.

**Context.** 0001 put MATLAB inside a container behind a FastAPI backend, so
teammates could explore the analysis in a browser. Every teammate already has
MATLAB (Stanford licenses), and ISETCam itself builds interactive windows
inside MATLAB. The container needed a second license activation per user
(fixed MAC address), took about a minute to start, and put a Python layer
between the interface and the physics.

**Options considered.**
- A. Keep the web app (0001).
- B. A `uifigure` window written as plain MATLAB code, calling `pinhole.api`.
- C. A Live Script with interactive controls.
- D. ISETCam's own viewers only (`sceneWindow`, `oiWindow`).

**Decision.** B, with a button that hands results to ISETCam's viewers (D).
Written as code rather than in App Designer, because `.mlapp` files are
binary and git cannot diff them. C suits single ideas better than a
dashboard.

**Consequences.**
- No Docker, Python, Node or HTTP API. Make, Git and the user's own MATLAB
  R2026b with the Image Processing Toolbox are the prerequisites.
- The backend/frontend rule carries over: `+pinhole` and `pinhole.api` are
  the backend and do all conversion and calculation; the window
  (`+pinhole/+app`) only draws. `pinhole.api` now takes and returns display
  units, with the unit in every name.
- ISETCam is pinned by commit in the Makefile and fetched by `make deps` into
  `deps/isetcam/` (not a submodule; see ARCHITECTURE.md).
- Tests run in the host's MATLAB (`matlab -batch`). Real-click tests need a
  desktop and are outside `make verify`.
- People without MATLAB cannot use the app. The web app stays on the
  `feature/web-app` branch, unmerged and unverified, if that is ever needed.
