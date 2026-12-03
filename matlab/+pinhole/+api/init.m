function info = init()
%INIT Prepare a MATLAB session to serve the web app.
%
%   info = pinhole.api.init()
%
%   Called once by the Python backend (src/app/engine.py) after it starts
%   MATLAB and adds the matlab/ folder to the path.  Adds ISETCam (from
%   ISETCAM_DIR), starts an ISETCam session without windows or waitbars.
%
%   Output struct info
%     matlabRelease - e.g. 'R2026b'
%     isetcamDir    - Folder ISETCam was loaded from
%     shapes        - Supported pinhole shapes (pinhole.aperture("list"))
%     scenes        - Supported scenes (pinhole.makeScene("list"))
%
%   See also startup_pinhole, ieInitSession.

startup_pinhole;
ieInitSession;
ieSessionSet('waitbar', false);

info.matlabRelease = ['R' version('-release')];
info.isetcamDir    = isetRootPath;
info.shapes        = cellstr(pinhole.aperture("list"));
info.scenes        = cellstr(pinhole.makeScene("list"));
end
