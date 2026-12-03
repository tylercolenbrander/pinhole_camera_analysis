function buildSweepTab(app)
%BUILDSWEEPTAB The "Sweep" tab: the diameter range, the button, two plots.
%
%   app.buildSweepTab()    (private; called by the constructor)
%
%   See also pinhole.app.Explorer, drawSweep.

lim = app.Info.limits;
t = uitab(app.Tabs, Title="Sweep");
g = uigridlayout(t, [2 2], RowHeight={34, '1x'});
row = uigridlayout(g, [1 7], ColumnWidth={'fit', 80, 'fit', 80, 'fit', 60, 'fit'}, ...
    Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="From (µm)");
app.SweepMinField = uieditfield(row, 'numeric', Value=100, Limits=lim.Diameter_um);
uilabel(row, Text="to (µm)");
app.SweepMaxField = uieditfield(row, 'numeric', Value=600, Limits=lim.Diameter_um);
uilabel(row, Text="diameters");
app.SweepCountField = uieditfield(row, 'numeric', Value=15, Limits=lim.NDiameters, ...
    RoundFractionalValues="on");
app.SweepButton = uibutton(row, Text="Run sweep", ButtonPushedFcn=@(~, ~) app.runSweep());
app.SweepMtfAxes = uiaxes(g);
app.SweepEeAxes = uiaxes(g);
end
