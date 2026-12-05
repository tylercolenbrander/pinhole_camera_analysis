function buildDistanceTab(app)
%BUILDDISTANCETAB The "Best vs distance" tab: ranges, Run and Clear, two plots.
%
%   app.buildDistanceTab()    (private; called by the constructor)
%
%   Each run adds the shape's best-diameter curve to the left plot, so
%   shapes can be compared; Clear empties the tab.
%
%   See also pinhole.app.Explorer, drawDistance, pinhole.api.bestVsDistanceCase.

lim = app.Info.limits;
t = uitab(app.Tabs, Title="Best vs distance");
g = uigridlayout(t, [4 2], RowHeight={30, 30, 22, '1x'});

row = uigridlayout(g, [1 7], ColumnWidth={'fit', 70, 'fit', 70, 'fit', 50, 'fit'}, ...
    Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Object distance from (m)");
app.DistanceMinField = uieditfield(row, 'numeric', Value=0.1, Limits=lim.ObjectDistance_m);
uilabel(row, Text="to (m)");
app.DistanceMaxField = uieditfield(row, 'numeric', Value=10, Limits=lim.ObjectDistance_m);
uilabel(row, Text="distances");
app.DistanceCountField = uieditfield(row, 'numeric', Value=5, Limits=lim.NDistances, ...
    RoundFractionalValues="on");
app.DistanceInfinityCheck = uicheckbox(row, Text="and at infinity", Value=true);

row = uigridlayout(g, [1 8], ...
    ColumnWidth={'fit', 70, 'fit', 70, 'fit', 50, 'fit', 'fit'}, Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Diameter from (µm)");
app.DistanceDiamMinField = uieditfield(row, 'numeric', Value=50, Limits=lim.Diameter_um);
uilabel(row, Text="to (µm)");
app.DistanceDiamMaxField = uieditfield(row, 'numeric', Value=600, Limits=lim.Diameter_um);
uilabel(row, Text="diameters");
app.DistanceDiamCountField = uieditfield(row, 'numeric', Value=15, Limits=lim.NDiameters, ...
    RoundFractionalValues="on");
app.DistanceButton = uibutton(row, Text="Run", ...
    ButtonPushedFcn=@(~, ~) app.runDistanceSweep());
app.DistanceClearButton = uibutton(row, Text="Clear", ...
    ButtonPushedFcn=@(~, ~) app.clearDistance());

hint = uilabel(g, FontColor=[0.5 0.5 0.5], Text="Uses the image distance, light, " + ...
    "shape and grid on the left (not its object distance). Each run adds a curve: " + ...
    "change the shape and run again to compare shapes.");
hint.Layout.Column = [1 2];
app.DistanceBestAxes = uiaxes(g);
app.DistanceMtfAxes = uiaxes(g);
end
