%% s_explorerScreenshots  Screenshots of the Pinhole Explorer for the README
%
% Opens the Pinhole Explorer, runs each panel with its default inputs (and a
% short sweep; best vs distance for the circle and the vertical slit; the
% light limit with the Nautilus values), and
% saves one PNG per tab in figures/explorer-*.png, plus explorer-shape.png
% (the first tab for the vertical slit).  Run it with `make screenshots`;
% it opens a window on the desktop for a few minutes.  The pictures are for people; nothing is checked here (the tests
% in tests/test_app.m do that).
%
% See also pinholeExplorer, exportapp.

startup_pinhole;
repoDir = fileparts(fileparts(mfilename('fullpath')));   % this script is in matlab/
outDir  = fullfile(repoDir, 'figures');

app = pinhole.app.Explorer();
cleanup = onCleanup(@() delete(app));
app.Figure.WindowState = 'normal';
app.Figure.Position = [80 80 1280 780];

app.computePsf();
app.SweepCountField.Value = 11;
app.runSweep();
app.renderScene();
app.runDistanceSweep();                         % circle, then the slit on top
app.ShapeDrop.Value = "slit-vertical";
app.runDistanceSweep();
app.ShapeDrop.Value = "circle";
app.useNautilus();                              % the light limit for Nautilus
app.runLightLimit();

tabs = app.Tabs.Children;
names = ["psf" "theory" "sweep" "distance" "light" "render" "best"];
for k = 1:numel(tabs)
    app.Tabs.SelectedTab = tabs(k);
    drawnow;
    pause(1);                                   % let the tab finish drawing
    file = fullfile(outDir, "explorer-" + names(k) + ".png");
    exportapp(app.Figure, file);
    fprintf('Saved %s\n', file);
end

% The first tab again, for a non-circular pinhole (the vertical slit), in
% the default eye (Nautilus's was set for the light limit)
app.ImageDistanceField.Value = 50;
app.WavelengthField.Value = 550;
app.MediumIndexField.Value = 1;
app.ShapeDrop.Value = "slit-vertical";
app.DiameterField.Value = 400;
app.computePsf();
app.Tabs.SelectedTab = tabs(1);
drawnow;
pause(1);
file = fullfile(outDir, "explorer-shape.png");
exportapp(app.Figure, file);
fprintf('Saved %s\n', file);
