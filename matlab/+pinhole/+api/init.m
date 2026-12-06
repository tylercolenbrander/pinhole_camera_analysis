function info = init()
%INIT Prepare a MATLAB session for the app and report its choices and limits.
%
%   info = pinhole.api.init()
%
%   Called once when the Pinhole Explorer opens.  Starts an ISETCam
%   session without waitbars (ISETCam windows can still be opened from the
%   app), and returns everything the app's controls need, so the app holds
%   no ranges or lists of its own.  Assumes startup_pinhole has run.
%
%   Output struct info
%     matlabRelease - e.g. "R2026b"
%     isetcamDir    - Folder ISETCam was loaded from
%     shapes        - Supported pinhole shapes (pinhole.aperture("list")),
%                     the identifiers the Shape inputs take
%     shapeLabels   - The same shapes as shown to people, in the same order
%                     (pinhole.aperture("labels"))
%     scenes        - Supported scenes (pinhole.makeScene("list"))
%     limits        - Range [min max] or choices for every pinhole.api input
%                     (see the private function limits)
%     nautilus      - The Nautilus eye in display units, named as the
%                     pinhole.api inputs (ImageDistance_mm, MediumIndex,
%                     Wavelength_nm, ReceptorDiameter_um, ...), plus
%                     PupilRange_um, DepthRanges_m, MeasuredAcuity_deg and
%                     Basis and Estimated (where each value came from;
%                     see pinhole.nautilus)
%
%   See also startup_pinhole, ieInitSession, pinhole.nautilus.

ieInitSession;
ieSessionSet('waitbar', false);

info.matlabRelease = "R" + string(version('-release'));
info.isetcamDir    = string(isetRootPath);
info.shapes        = pinhole.aperture("list");
info.shapeLabels   = pinhole.aperture("labels");
info.scenes        = pinhole.makeScene("list");
info.limits        = limits();
info.nautilus      = nautilusDisplay();
end
