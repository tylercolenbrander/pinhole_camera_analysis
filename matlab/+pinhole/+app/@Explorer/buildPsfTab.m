function buildPsfTab(app)
%BUILDPSFTAB The "PSF and MTF" tab: PSF, MTF, the shape and the metrics.
%
%   app.buildPsfTab()    (private; called by the constructor)
%
%   See also pinhole.app.Explorer, drawPsf.

t = uitab(app.Tabs, Title="PSF and MTF");
g = uigridlayout(t, [2 3], ColumnWidth={'1x', '1x', 280}, RowHeight={230, '1x'});
app.PsfAxes = uiaxes(g);
app.PsfAxes.Layout.Row = [1 2]; app.PsfAxes.Layout.Column = 1;
app.MtfAxes = uiaxes(g);
app.MtfAxes.Layout.Row = [1 2]; app.MtfAxes.Layout.Column = 2;
app.ShapeAxes = uiaxes(g);
app.ShapeAxes.Layout.Row = 1; app.ShapeAxes.Layout.Column = 3;
app.ShapeAxes.Toolbar.Visible = "off";
app.MetricsText = uitextarea(g, Editable="off", FontName="Consolas");
app.MetricsText.Layout.Row = 2; app.MetricsText.Layout.Column = 3;
end
