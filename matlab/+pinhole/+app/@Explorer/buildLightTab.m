function buildLightTab(app)
%BUILDLIGHTTAB The "Light limit" tab: photon-noise inputs, Run, two plots.
%
%   app.buildLightTab()    (private; called by the constructor)
%
%   The receptor and light inputs start at the Nautilus values
%   (pinhole.api.init().nautilus); "Use Nautilus values" also sets the
%   image distance, light, wavelength and medium on the left.
%
%   See also pinhole.app.Explorer, drawLight, pinhole.api.photonCase.

lim = app.Info.limits;
n = app.Info.nautilus;
t = uitab(app.Tabs, Title="Light limit");
g = uigridlayout(t, [5 2], RowHeight={30, 30, 30, 22, '1x'}, ColumnWidth={'3x', '2x'});

row = uigridlayout(g, [1 12], ColumnWidth={'fit', 65, 'fit', 65, 'fit', 45, ...
    'fit', 55, 'fit', 55, 'fit', 45}, Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Diameter from (µm)");
app.LightDiamMinField = uieditfield(row, 'numeric', Value=40, Limits=lim.Diameter_um);
uilabel(row, Text="to (µm)");
app.LightDiamMaxField = uieditfield(row, 'numeric', Value=4000, Limits=lim.Diameter_um);
uilabel(row, Text="diameters");
app.LightDiamCountField = uieditfield(row, 'numeric', Value=21, Limits=lim.NDiameters, ...
    RoundFractionalValues="on");
uilabel(row, Text="   Light from (lit)");
app.RadianceMinField = uieditfield(row, 'numeric', Value=8, Limits=lim.Radiance_lit, ...
    Tooltip="lit: log10 photons per m^2 s sr nm. Starlight about 9, sunlight about 18.");
uilabel(row, Text="to (lit)");
app.RadianceMaxField = uieditfield(row, 'numeric', Value=19, Limits=lim.Radiance_lit);
uilabel(row, Text="levels");
app.RadianceCountField = uieditfield(row, 'numeric', Value=12, Limits=lim.NRadiances, ...
    RoundFractionalValues="on");

row = uigridlayout(g, [1 12], ColumnWidth={'fit', 50, 'fit', 55, 'fit', 55, ...
    'fit', 55, 'fit', 50, 'fit', 50}, Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Receptor d (µm)");
app.ReceptorField = uieditfield(row, 'numeric', Value=n.ReceptorDiameter_um, ...
    Limits=lim.ReceptorDiameter_um);
uilabel(row, Text="Integration (ms)");
app.IntegrationField = uieditfield(row, 'numeric', Value=n.IntegrationTime_ms, ...
    Limits=lim.IntegrationTime_ms);
uilabel(row, Text="Efficiency");
app.EfficiencyField = uieditfield(row, 'numeric', Value=n.Efficiency, ...
    Limits=lim.Efficiency, ValueDisplayFormat="%.3g", ...
    Tooltip="Fraction of the photons reaching a receptor that it uses");
uilabel(row, Text="Band (nm)");
app.BandwidthField = uieditfield(row, 'numeric', Value=n.Bandwidth_nm, ...
    Limits=lim.Bandwidth_nm, Tooltip="Width of the band the receptor absorbs");
uilabel(row, Text="Contrast C");
app.ContrastField = uieditfield(row, 'numeric', Value=1, Limits=lim.Contrast, ...
    Tooltip="Contrast of the grating; natural scenes about 0.3");
uilabel(row, Text="Threshold k");
app.ThresholdField = uieditfield(row, 'numeric', Value=1, Limits=lim.Threshold, ...
    Tooltip="Noise standard deviations needed to see the grating; 2 for reliable detection");

row = uigridlayout(g, [1 6], ColumnWidth={'fit', 55, 'fit', 60, 'fit', 'fit'}, Padding=0);
row.Layout.Column = [1 2];
uilabel(row, Text="Surface (lit)");
app.SurfaceRadianceField = uieditfield(row, 'numeric', Value=n.SurfaceRadiance_lit, ...
    Limits=lim.Radiance_lit, Tooltip="Daylight radiance just below the sea surface");
uilabel(row, Text="Water Kd (1/m)");
app.AttenuationField = uieditfield(row, 'numeric', Value=n.Attenuation_per_m, ...
    Limits=lim.Attenuation_per_m, ValueDisplayFormat="%.3g", ...
    Tooltip="Diffuse attenuation of daylight with depth");
app.NautilusButton = uibutton(row, Text="Use Nautilus values", ...
    ButtonPushedFcn=@(~, ~) app.useNautilus(), ...
    Tooltip="Estimates, not measured in Nautilus: " + strjoin(n.Estimated, ", ") + ' (how each was estimated: see the README)');
app.LightButton = uibutton(row, Text="Run", ButtonPushedFcn=@(~, ~) app.runLightLimit());

hint = uilabel(g, FontColor=[0.5 0.5 0.5], Text="Uses L, object distance, wavelength " + ...
    "(one, whatever the source), medium, shape and samples from the left. " + ...
    "Shaded: Nautilus's pupils, acuity and daytime depths.");
hint.Layout.Column = [1 2];
app.LightAngleAxes = uiaxes(g);
app.LightBestAxes = uiaxes(g);
end
