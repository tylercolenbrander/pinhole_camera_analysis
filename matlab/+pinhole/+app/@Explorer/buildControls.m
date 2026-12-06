function buildControls(app, parent)
%BUILDCONTROLS The left-hand panel with the inputs every calculation shares.
%
%   app.buildControls(parent)    (private; called by the constructor)
%
%   Every range and list comes from app.Info (pinhole.api.init).
%
%   See also pinhole.app.Explorer.

lim = app.Info.limits;
panel = uipanel(parent, Title="Pinhole");
g = uigridlayout(panel, [14 2], ColumnWidth={'1x', 110}, ...
    RowHeight=[repmat({24}, 1, 12), {36}, {'1x'}]);

app.DiameterField = numberRow(g, 1, "Diameter D (µm)", 229, lim.Diameter_um);
app.DiameterField.Tooltip = "For a shape: the diameter of the circle that encloses it";
app.ImageDistanceField = numberRow(g, 2, "Image distance L (mm)", 50, lim.ImageDistance_mm);
app.InfinityCheck = uicheckbox(g, Text="Object at infinity", Value=true, ...
    ValueChangedFcn=@(~, ~) app.syncEnable());
app.InfinityCheck.Layout.Row = 3; app.InfinityCheck.Layout.Column = [1 2];
app.ObjectDistanceField = numberRow(g, 4, "Object distance (m)", 1, lim.ObjectDistance_m);
app.SourceDrop = dropRow(g, 5, "Light", lim.Sources, "mono");
app.SourceDrop.ValueChangedFcn = @(~, ~) app.syncEnable();
app.WavelengthField = numberRow(g, 6, "Wavelength (nm)", 550, lim.Wavelength_nm);
app.MediumIndexField = numberRow(g, 7, "Medium index n", 1, lim.MediumIndex);
app.MediumIndexField.Tooltip = "1 for air, 1.34 for seawater filling the eye (Nautilus). Rendering is air only.";

app.ShapeDrop = uidropdown(g, Items=app.Info.shapeLabels, ...   % shown to people
    ItemsData=app.Info.shapes, Value=app.Info.shapes(1));        % passed to pinhole.api
label(g, 8, "Shape"); place(app.ShapeDrop, 8);
app.ShapeDrop.ValueChangedFcn = @(~, ~) app.syncEnable();
app.ChooseShapeButton = uibutton(g, Text="Choose shape...", ...
    Tooltip="A black-and-white PNG: white is open (see the README)", ...
    ButtonPushedFcn=@(~, ~) app.chooseShapeFile());
label(g, 9, "Shape file"); place(app.ChooseShapeButton, 9);
app.ShapeFileLabel = uilabel(g, Text="No shape file chosen", FontColor=[0.5 0.5 0.5]);
app.ShapeFileLabel.Layout.Row = 10; app.ShapeFileLabel.Layout.Column = [1 2];

app.NPixelsDrop = uidropdown(g, Items=string(lim.NPixels), ItemsData=lim.NPixels, Value=1024);
label(g, 11, "Grid samples per side"); place(app.NPixelsDrop, 11);
app.PupilSamplesField = numberRow(g, 12, "Samples across pinhole", 128, lim.PupilSamples);
app.PupilSamplesField.RoundFractionalValues = "on";

app.ComputeButton = uibutton(g, Text="Compute PSF and theory", ...
    ButtonPushedFcn=@(~, ~) app.computePsf());
app.ComputeButton.Layout.Row = 13; app.ComputeButton.Layout.Column = [1 2];

app.StatusLabel = uilabel(g, Text="Ready. ISETCam from " + app.Info.isetcamDir, ...
    WordWrap="on", VerticalAlignment="top");
app.StatusLabel.Layout.Row = 14; app.StatusLabel.Layout.Column = [1 2];
end

function field = numberRow(g, row, text, value, limits)
%NUMBERROW A label and a numeric field limited to the backend's range.
label(g, row, text);
field = uieditfield(g, 'numeric', Value=value, Limits=limits, ValueDisplayFormat='%.6g');
place(field, row);
end

function drop = dropRow(g, row, text, items, value)
%DROPROW A label and a drop-down list.
label(g, row, text);
drop = uidropdown(g, Items=items, Value=value);
place(drop, row);
end

function label(g, row, text)
%LABEL A label in column 1 of the given row.
l = uilabel(g, Text=text);
l.Layout.Row = row; l.Layout.Column = 1;
end

function place(control, row)
%PLACE Put a control in column 2 of the given row.
control.Layout.Row = row; control.Layout.Column = 2;
end
