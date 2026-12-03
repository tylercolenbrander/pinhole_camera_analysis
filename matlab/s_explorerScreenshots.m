%% s_explorerScreenshots  Screenshots of the Pinhole Explorer for the README
%
% Opens the Pinhole Explorer, runs each panel with its default inputs (and a
% short sweep), and saves one PNG per tab in figures/explorer-*.png.  Run it
% with `make screenshots`; it opens a window on the desktop for about a
% minute.  The pictures are for people; nothing is checked here (the tests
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

tabs = app.Tabs.Children;
names = ["psf" "theory" "sweep" "render" "best"];
for k = 1:numel(tabs)
    app.Tabs.SelectedTab = tabs(k);
    drawnow;
    pause(1);                                   % let the tab finish drawing
    file = fullfile(outDir, "explorer-" + names(k) + ".png");
    exportapp(app.Figure, file);
    fprintf('Saved %s\n', file);
end
