function app = pinholeExplorer()
%PINHOLEEXPLORER Open the Pinhole Explorer window.
%
%   pinholeExplorer
%   app = pinholeExplorer()
%
%   Puts ISETCam and this code on the path (startup_pinhole) and opens the
%   window.  If it is already open, brings it to the front instead of
%   opening a second one.  `make app` starts MATLAB and runs this.
%
%   Output
%     app - The pinhole.app.Explorer object
%
%   See also pinhole.app.Explorer, startup_pinhole.

startup_pinhole;
existing = findall(groot, 'Type', 'figure', 'Tag', 'PinholeExplorer');
if ~isempty(existing) && isa(existing(1).UserData, 'pinhole.app.Explorer')
    app = existing(1).UserData;
    figure(app.Figure);
    return
end
app = pinhole.app.Explorer();
end
