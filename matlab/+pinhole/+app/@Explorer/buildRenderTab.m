function buildRenderTab(app)
%BUILDRENDERTAB The "Render" tab: scene controls, the image, the scene, notes.
%
%   app.buildRenderTab()    (private; called by the constructor)
%
%   See also pinhole.app.Explorer, drawRender.

lim = app.Info.limits;
t = uitab(app.Tabs, Title="Render");
g = uigridlayout(t, [4 2], RowHeight={34, 22, '2x', '1x'}, ColumnWidth={'2x', '1x'});
row = uigridlayout(g, [1 9], ...
    ColumnWidth={'fit', 120, 'fit', 'fit', 70, 'fit', 60, 'fit', 'fit'}, Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Scene");
app.SceneDrop = uidropdown(row, Items=app.Info.scenes, Value=app.Info.scenes(1), ...
    ValueChangedFcn=@(~, ~) app.syncEnable());
app.ChooseImageButton = uibutton(row, Text="Choose image...", ...
    ButtonPushedFcn=@(~, ~) app.chooseImageFile());
uilabel(row, Text="Rows");
app.ImageRowsDrop = uidropdown(row, Items=string(lim.ImageRows), ...
    ItemsData=lim.ImageRows, Value=384, ...
    Tooltip="Rows the image is resized to; more rows render more slowly");
uilabel(row, Text="Field of view (°)");
app.FieldOfViewField = uieditfield(row, 'numeric', Value=16, Limits=lim.FieldOfView_deg);
app.RenderButton = uibutton(row, Text="Render scene", ...
    ButtonPushedFcn=@(~, ~) app.renderScene());
app.OiWindowButton = uibutton(row, Text="Open in oiWindow", Enable="off", ...
    ButtonPushedFcn=@(~, ~) app.openInOiWindow());
app.ImageFileLabel = uilabel(g, Text="No image file chosen", FontColor=[0.5 0.5 0.5]);
app.ImageFileLabel.Layout.Row = 2; app.ImageFileLabel.Layout.Column = [1 2];
app.RenderAxes = uiaxes(g);
app.RenderAxes.Layout.Row = [3 4]; app.RenderAxes.Layout.Column = 1;
app.SceneAxes = uiaxes(g);
app.SceneAxes.Layout.Row = 3; app.SceneAxes.Layout.Column = 2;
app.SceneAxes.Toolbar.Visible = "off";      % it covered the title
app.RenderText = uitextarea(g, Editable="off");
app.RenderText.Layout.Row = 4; app.RenderText.Layout.Column = 2;
end
