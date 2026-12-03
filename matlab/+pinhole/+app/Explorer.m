classdef Explorer < handle
    %EXPLORER The Pinhole Explorer: a window over the pinhole.api backend.
    %
    %   app = pinhole.app.Explorer()
    %   app = pinhole.app.Explorer(Visible=false)    % hidden, for tests
    %
    %   Open it with pinholeExplorer (or `make app`), which first puts
    %   ISETCam on the path.  This class is the frontend: it builds the
    %   controls, passes their values unchanged to one pinhole.api function
    %   per button, and plots the returned fields unchanged.  It does no
    %   unit conversion and no arithmetic on results.  Control ranges and
    %   lists come from pinhole.api.init.
    %
    %   Public methods (one per button, also called by the tests)
    %     computePsf      - PSF, MTF, metrics and theory curves
    %     runSweep        - Metrics over a range of diameters
    %     renderScene     - A test scene imaged through the pinhole
    %     chooseImageFile - The image for the "image-file" scene (a file
    %                       dialog, or a path given by the caller)
    %     openInOiWindow  - The last rendering in ISETCam's oiWindow
    %
    %   The last result of each call is kept (LastPsf, LastTheory,
    %   LastSweep, LastRender) and the last error message in LastError.
    %
    %   See also pinholeExplorer, pinhole.api.init, pinhole.api.psfCase.

    properties (SetAccess = private)
        Figure          matlab.ui.Figure
        Info            struct      % pinhole.api.init(): limits, shapes, scenes

        % Inputs shared by every calculation
        DiameterField
        ImageDistanceField
        InfinityCheck
        ObjectDistanceField
        SourceDrop
        WavelengthField
        ShapeDrop
        NPixelsDrop
        PupilSamplesField
        ComputeButton

        % Sweep inputs
        SweepMinField
        SweepMaxField
        SweepCountField
        SweepButton

        % Render inputs
        SceneDrop
        ChooseImageButton
        ImageRowsDrop
        ImageFileLabel
        FieldOfViewField
        RenderButton
        OiWindowButton
        ImageFile   string = ""     % path chosen for the "image-file" scene

        % Outputs
        Tabs
        PsfAxes
        MtfAxes
        MetricsText
        TheoryAxes
        SweepMtfAxes
        SweepEeAxes
        RenderAxes
        SceneAxes
        RenderText
        BestTable
        StatusLabel

        % Last results from pinhole.api, and the last error message
        LastPsf     struct = struct([])
        LastTheory  struct = struct([])
        LastSweep   struct = struct([])
        LastRender  struct = struct([])
        LastError   string = ""
    end

    methods
        function app = Explorer(opts)
            %EXPLORER Build the window and start the ISETCam session.
            arguments
                opts.Visible (1,1) logical = true
            end
            app.Info = pinhole.api.init();
            app.Figure = uifigure(Name="Pinhole Explorer", Tag="PinholeExplorer", ...
                Position=[80 80 1280 780], Visible="off", ...
                CloseRequestFcn=@(~, ~) delete(app));
            app.Figure.UserData = app;
            root = uigridlayout(app.Figure, [1 2], ColumnWidth={300, '1x'});
            app.buildControls(root);
            app.buildTabs(root);
            app.showBestTable();
            app.Figure.Visible = opts.Visible;
        end

        function delete(app)
            %DELETE Close the window.  The path and ISETCam session stay.
            if ~isempty(app.Figure) && isvalid(app.Figure)
                delete(app.Figure);
            end
        end

        function computePsf(app)
            %COMPUTEPSF PSF, MTF, metrics (pinhole.api.psfCase) and theory curves.
            done = app.busy("Computing the PSF ...");  %#ok<NASGU> closes the dialog when done
            try
                psf = pinhole.api.psfCase(app.psfInputs{:});
                theory = pinhole.api.theoryCurves(app.geometryInputs{:}, app.lightInputs{:});
            catch err
                app.clearPsf();
                app.fail(err);
                return
            end
            app.LastPsf = psf;
            app.LastTheory = theory;
            app.LastError = "";
            app.drawPsf(psf);
            app.drawTheory(theory);
            app.StatusLabel.Text = "PSF computed.";
        end

        function runSweep(app)
            %RUNSWEEP Metrics over a range of diameters (pinhole.api.sweepCase).
            done = app.busy("Running the sweep (broadband light takes minutes) ...");  %#ok<NASGU>
            try
                args = [{"DiameterMin_um", app.SweepMinField.Value, ...
                    "DiameterMax_um", app.SweepMaxField.Value, ...
                    "NDiameters", app.SweepCountField.Value}, ...
                    app.geometryInputs, app.lightInputs, app.gridInputs];
                sweep = pinhole.api.sweepCase(args{:});
            catch err
                app.clearSweep();
                app.fail(err);
                return
            end
            app.LastSweep = sweep;
            app.LastError = "";
            app.drawSweep(sweep);
            app.StatusLabel.Text = "Sweep finished.";
        end

        function renderScene(app)
            %RENDERSCENE A test scene through the pinhole (pinhole.api.renderCase).
            done = app.busy("Rendering the scene ...");  %#ok<NASGU>
            try
                args = [{"Scene", app.SceneDrop.Value, ...
                    "ImageFile", app.ImageFile, ...
                    "ImageRows", app.ImageRowsDrop.Value, ...
                    "FieldOfView_deg", app.FieldOfViewField.Value, ...
                    "Diameter_um", app.DiameterField.Value, ...
                    "Shape", app.ShapeDrop.Value}, app.geometryInputs];
                render = pinhole.api.renderCase(args{:});
            catch err
                app.clearRender();
                app.fail(err);
                return
            end
            app.LastRender = render;
            app.LastError = "";
            app.drawRender(render);
            app.OiWindowButton.Enable = "on";
            app.StatusLabel.Text = "Scene rendered.";
        end

        function chooseImageFile(app, file)
            %CHOOSEIMAGEFILE Pick the image for the "image-file" scene.
            %   app.chooseImageFile()      opens a file dialog
            %   app.chooseImageFile(file)  uses the given path (tests)
            %   The path is passed to pinhole.api.renderCase unchanged,
            %   which checks it when the scene is rendered.
            arguments
                app
                file (1,1) string = missing
            end
            if ismissing(file)
                patterns = strjoin("*." + app.Info.limits.ImageFileExtensions, ";");
                [name, folder] = uigetfile({char(patterns), 'Images'}, ...
                    'Choose an image to render');
                figure(app.Figure);             % the dialog takes the focus
                if isequal(name, 0)
                    return                      % cancelled: keep the last choice
                end
                file = string(fullfile(folder, name));
            end
            app.ImageFile = file;
            app.ImageFileLabel.Text = char(file);
            app.ImageFileLabel.Tooltip = char(file);
        end

        function openInOiWindow(app)
            %OPENINOIWINDOW Show the last rendering in ISETCam's oiWindow.
            if isempty(app.LastRender)
                return
            end
            try
                oiWindow(app.LastRender.oi);
            catch err
                app.fail(err);
            end
        end
    end

    % ---------------------------------------------------------------------
    % Inputs: control values, passed on unchanged
    % ---------------------------------------------------------------------
    methods (Access = private)
        function args = geometryInputs(app)
            %GEOMETRYINPUTS Image and object distance, as typed.
            if app.InfinityCheck.Value
                objectDistance = Inf;     % "at infinity" is the input itself
            else
                objectDistance = app.ObjectDistanceField.Value;
            end
            args = {"ImageDistance_mm", app.ImageDistanceField.Value, ...
                "ObjectDistance_m", objectDistance};
        end

        function args = lightInputs(app)
            %LIGHTINPUTS Source and wavelength, as chosen.
            args = {"Source", app.SourceDrop.Value, ...
                "Wavelength_nm", app.WavelengthField.Value};
        end

        function args = gridInputs(app)
            %GRIDINPUTS Shape and sampling, as chosen.
            args = {"Shape", app.ShapeDrop.Value, ...
                "NPixels", app.NPixelsDrop.Value, ...
                "PupilSamples", app.PupilSamplesField.Value};
        end

        function args = psfInputs(app)
            %PSFINPUTS Everything pinhole.api.psfCase takes.
            args = [{"Diameter_um", app.DiameterField.Value}, ...
                app.geometryInputs, app.lightInputs, app.gridInputs];
        end
    end

    % ---------------------------------------------------------------------
    % Drawing: returned fields, plotted unchanged
    % ---------------------------------------------------------------------
    methods (Access = private)
        function drawPsf(app, r)
            %DRAWPSF PSF image, MTF curve and the metrics text.
            imagesc(app.PsfAxes, r.psf.x_um, r.psf.x_um, r.psf.image);
            axis(app.PsfAxes, 'image');
            colormap(app.PsfAxes, gray);
            xlabel(app.PsfAxes, 'x (\mum)'); ylabel(app.PsfAxes, 'y (\mum)');
            title(app.PsfAxes, 'PSF (peak = 1)');

            plot(app.MtfAxes, r.mtf.freq_cyc_per_mm, r.mtf.values, 'LineWidth', 1.5);
            yline(app.MtfAxes, 0.5, ':', 'MTF = 0.5');
            if isfinite(r.metrics.mtf50_cyc_per_mm)
                xline(app.MtfAxes, r.metrics.mtf50_cyc_per_mm, '--', 'MTF50');
            end
            xlabel(app.MtfAxes, 'Spatial frequency (cyc/mm)'); ylabel(app.MtfAxes, 'MTF');
            title(app.MtfAxes, 'Radially averaged MTF');
            grid(app.MtfAxes, 'on');

            m = r.metrics; t = r.theory; s = r.sampling;
            app.MetricsText.Value = [
                sprintf("MTF50            %.4g cyc/mm", m.mtf50_cyc_per_mm)
                sprintf("EE50 diameter    %.4g um", m.ee50_um)
                sprintf("Peak gain        %.4g", m.peakGain)
                sprintf("On-axis gain     %.4g", m.axialGain)
                ""
                sprintf("Theory at %g nm:", t.wavelength_nm)
                sprintf("Geometric blur   %.4g um", t.geometricBlur_um)
                sprintf("Airy diameter    %.4g um", t.airyDiameter_um)
                sprintf("9.3.3 crossover  %.4g um", t.crossover_um)
                sprintf("Rayleigh rule    %.4g um", t.rayleigh_um)
                sprintf("One Fresnel zone %.4g um", t.oneFresnelZone_um)
                sprintf("Fresnel number   %.4g", t.fresnelNumber)
                sprintf("Leff             %.4g mm", t.effectiveDistance_mm)
                sprintf("Defocus          %.4g diopters", s.defocus_diopters)
                ""
                sprintf("Grid %d, dx %.3g um, %.0f samples across", ...
                    s.nPixels, s.dx_um, s.pupilSamples)
                ];
        end

        function drawTheory(app, r)
            %DRAWTHEORY Geometric blur and Airy diameter versus diameter.
            ax = app.TheoryAxes;
            loglog(ax, r.diameters_um, r.geometricBlur_um, 'LineWidth', 1.5, ...
                'DisplayName', 'Geometric blur');
            hold(ax, 'on');
            loglog(ax, r.diameters_um, r.airyDiameter_um, '--', 'LineWidth', 1.5, ...
                'DisplayName', 'Airy diameter');
            % Reference lines are named in the legend: xline labels do not
            % render on log axes.
            app.referenceLines(ax, r);
            xline(ax, r.oneFresnelZone_um, '--', 'LineWidth', 1, 'DisplayName', ...
                sprintf('One Fresnel zone %.4g \\mum', r.oneFresnelZone_um));
            if ~isempty(app.LastPsf)
                xline(ax, app.DiameterField.Value, '-', 'LineWidth', 1.5, ...
                    'DisplayName', sprintf('This pinhole %.4g \\mum', app.DiameterField.Value));
            end
            hold(ax, 'off');
            xlabel(ax, 'Pinhole diameter (\mum)'); ylabel(ax, 'Blur diameter (\mum)');
            title(ax, sprintf('Closed-form blur at %g nm', r.theoryWavelength_nm));
            legend(ax, 'Location', 'northwest'); grid(ax, 'on');
        end

        function drawSweep(app, r)
            %DRAWSWEEP MTF50 and EE50 versus diameter, with the best values.
            ax = app.SweepMtfAxes;
            semilogx(ax, r.diameters_um, r.mtf50_cyc_per_mm, 'o-', 'LineWidth', 1.5, ...
                'DisplayName', 'MTF50');
            app.markDiameters(ax, r, r.best.mtf50_um, 'Best MTF50');
            xlabel(ax, 'Pinhole diameter (\mum)'); ylabel(ax, 'MTF50 (cyc/mm)');
            title(ax, 'Sharpness: MTF50 (higher is sharper)'); grid(ax, 'on');

            ax = app.SweepEeAxes;
            semilogx(ax, r.diameters_um, r.ee50_um, 's-', 'LineWidth', 1.5, ...
                'DisplayName', 'EE50 diameter');
            app.markDiameters(ax, r, r.best.ee50_um, 'Best EE50');
            xlabel(ax, 'Pinhole diameter (\mum)'); ylabel(ax, 'EE50 diameter (\mum)');
            title(ax, 'Blur: 50% encircled energy (lower is sharper)'); grid(ax, 'on');
        end

        function markDiameters(app, ax, r, best, bestLabel)
            %MARKDIAMETERS Vertical lines at the best and closed-form diameters.
            hold(ax, 'on');
            if isfinite(best)
                xline(ax, best, '-', 'LineWidth', 1.5, ...
                    'DisplayName', sprintf('%s %.4g \\mum', bestLabel, best));
            end
            app.referenceLines(ax, r);
            hold(ax, 'off');
            legend(ax, 'Location', 'best');
        end

        function referenceLines(~, ax, r)
            %REFERENCELINES The 9.3.3 crossover and Rayleigh's rule, named for the legend.
            xline(ax, r.crossover_um, ':', 'LineWidth', 1.5, ...
                'DisplayName', sprintf('9.3.3 crossover %.4g \\mum', r.crossover_um));
            xline(ax, r.rayleigh_um, '-.', 'LineWidth', 1.5, ...
                'DisplayName', sprintf('Rayleigh 1.9\\surd(\\lambdaL) %.4g \\mum', r.rayleigh_um));
        end

        function drawRender(app, r)
            %DRAWRENDER The rendered image on the image plane, and the scene.
            image(app.RenderAxes, 'XData', r.imageX_mm, 'YData', r.imageY_mm, ...
                'CData', r.image);
            axis(app.RenderAxes, 'image');
            app.RenderAxes.YDir = 'reverse';
            xlabel(app.RenderAxes, 'x on the image plane (mm)');
            ylabel(app.RenderAxes, 'y (mm)');
            title(app.RenderAxes, 'Through the pinhole');

            image(app.SceneAxes, r.sceneImage);
            axis(app.SceneAxes, 'image', 'off');
            title(app.SceneAxes, 'Scene, no blur');

            if isfinite(r.sceneWidth_m)
                sceneWidth = sprintf("Scene width at the object: %.4g m", r.sceneWidth_m);
            else
                sceneWidth = "Object at infinity";
            end
            lines = [r.description
                sprintf("Image width on the film: %.4g mm", r.imageWidth_mm)
                sceneWidth];
            if isfinite(r.edgeMTF50_cyc_per_mm)
                lines(end+1) = sprintf("MTF50: slanted edge %.4g, white-light PSF %.4g cyc/mm", ...
                    r.edgeMTF50_cyc_per_mm, r.psfMTF50_cyc_per_mm);
            end
            app.RenderText.Value = [lines; r.notes(:)];
        end

        function showBestTable(app)
            %SHOWBESTTABLE The precomputed table, or why it is missing.
            try
                app.BestTable.Data = pinhole.api.bestTable();
            catch err
                app.BestTable.Data = table(string(err.message), VariableNames="Message");
            end
        end

        % --- Clearing a panel when its calculation fails -----------------
        function clearPsf(app)
            cla(app.PsfAxes); cla(app.MtfAxes); cla(app.TheoryAxes);
            app.MetricsText.Value = "";
            app.LastPsf = struct([]); app.LastTheory = struct([]);
        end

        function clearSweep(app)
            cla(app.SweepMtfAxes); cla(app.SweepEeAxes);
            app.LastSweep = struct([]);
        end

        function clearRender(app)
            cla(app.RenderAxes); cla(app.SceneAxes);
            app.RenderText.Value = "";
            app.LastRender = struct([]);
            app.OiWindowButton.Enable = "off";
        end

        function fail(app, err)
            %FAIL Show an error to the user and keep its message.
            app.LastError = string(err.message);
            app.StatusLabel.Text = "Error: " + err.message;
            if app.Figure.Visible
                uialert(app.Figure, err.message, 'Could not compute');
            end
        end

        function done = busy(app, message)
            %BUSY Disable the buttons and show progress until done is cleared.
            buttons = [app.ComputeButton app.SweepButton app.RenderButton];
            set(buttons, 'Enable', 'off');
            app.StatusLabel.Text = message;
            dlg = [];
            if app.Figure.Visible
                dlg = uiprogressdlg(app.Figure, Message=message, Indeterminate="on");
            end
            drawnow;
            done = onCleanup(@() finish(buttons, dlg));
            function finish(buttons, dlg)
                set(buttons(isvalid(buttons)), 'Enable', 'on');
                if ~isempty(dlg) && isvalid(dlg)
                    close(dlg);
                end
            end
        end
    end

    % ---------------------------------------------------------------------
    % Layout
    % ---------------------------------------------------------------------
    methods (Access = private)
        function buildControls(app, parent)
            %BUILDCONTROLS The left-hand panel with the shared inputs.
            lim = app.Info.limits;
            panel = uipanel(parent, Title="Pinhole");
            g = uigridlayout(panel, [13 2], ColumnWidth={'1x', 110}, ...
                RowHeight=[repmat({24}, 1, 11), {36}, {'1x'}]);

            app.DiameterField = numberRow(g, 1, "Diameter (µm)", 229, lim.Diameter_um);
            app.ImageDistanceField = numberRow(g, 2, "Image distance L (mm)", 50, ...
                lim.ImageDistance_mm);
            app.InfinityCheck = uicheckbox(g, Text="Object at infinity", Value=true, ...
                ValueChangedFcn=@(~, ~) app.syncEnable());
            app.InfinityCheck.Layout.Row = 3; app.InfinityCheck.Layout.Column = [1 2];
            app.ObjectDistanceField = numberRow(g, 4, "Object distance (m)", 1, ...
                lim.ObjectDistance_m);
            app.SourceDrop = dropRow(g, 5, "Light", lim.Sources, "mono");
            app.SourceDrop.ValueChangedFcn = @(~, ~) app.syncEnable();
            app.WavelengthField = numberRow(g, 6, "Wavelength (nm)", 550, lim.Wavelength_nm);
            app.ShapeDrop = dropRow(g, 7, "Shape", app.Info.shapes, app.Info.shapes(1));
            app.NPixelsDrop = uidropdown(g, Items=string(lim.NPixels), ...
                ItemsData=lim.NPixels, Value=1024);
            label(g, 8, "Grid samples per side"); place(app.NPixelsDrop, 8);
            app.PupilSamplesField = numberRow(g, 9, "Samples across pinhole", 128, ...
                lim.PupilSamples);
            app.PupilSamplesField.RoundFractionalValues = "on";

            app.ComputeButton = uibutton(g, Text="Compute PSF and theory", ...
                ButtonPushedFcn=@(~, ~) app.computePsf());
            app.ComputeButton.Layout.Row = 12; app.ComputeButton.Layout.Column = [1 2];

            app.StatusLabel = uilabel(g, Text="Ready. ISETCam from " + app.Info.isetcamDir, ...
                WordWrap="on", VerticalAlignment="top");
            app.StatusLabel.Layout.Row = 13; app.StatusLabel.Layout.Column = [1 2];
            app.syncEnable();
        end

        function buildTabs(app, parent)
            %BUILDTABS One tab per result.
            lim = app.Info.limits;
            app.Tabs = uitabgroup(parent);

            t = uitab(app.Tabs, Title="PSF and MTF");
            g = uigridlayout(t, [1 3], ColumnWidth={'1x', '1x', 280});
            app.PsfAxes = uiaxes(g);
            app.MtfAxes = uiaxes(g);
            app.MetricsText = uitextarea(g, Editable="off", FontName="Consolas");

            t = uitab(app.Tabs, Title="Theory");
            g = uigridlayout(t, [1 1]);
            app.TheoryAxes = uiaxes(g);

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
            app.SweepButton = uibutton(row, Text="Run sweep", ...
                ButtonPushedFcn=@(~, ~) app.runSweep());
            app.SweepMtfAxes = uiaxes(g);
            app.SweepEeAxes = uiaxes(g);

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
            app.FieldOfViewField = uieditfield(row, 'numeric', Value=16, ...
                Limits=lim.FieldOfView_deg);
            app.RenderButton = uibutton(row, Text="Render scene", ...
                ButtonPushedFcn=@(~, ~) app.renderScene());
            app.OiWindowButton = uibutton(row, Text="Open in oiWindow", Enable="off", ...
                ButtonPushedFcn=@(~, ~) app.openInOiWindow());
            app.ImageFileLabel = uilabel(g, Text="No image file chosen", ...
                FontColor=[0.4 0.4 0.4]);
            app.ImageFileLabel.Layout.Row = 2; app.ImageFileLabel.Layout.Column = [1 2];
            app.RenderAxes = uiaxes(g);
            app.RenderAxes.Layout.Row = [3 4]; app.RenderAxes.Layout.Column = 1;
            app.SceneAxes = uiaxes(g);
            app.SceneAxes.Layout.Row = 3; app.SceneAxes.Layout.Column = 2;
            app.SceneAxes.Toolbar.Visible = "off";      % it covered the title
            app.RenderText = uitextarea(g, Editable="off");
            app.RenderText.Layout.Row = 4; app.RenderText.Layout.Column = 2;

            t = uitab(app.Tabs, Title="Best diameters");
            g = uigridlayout(t, [2 1], RowHeight={'fit', '1x'});
            uilabel(g, WordWrap="on", Text="Precomputed by s_pinholeSweep " + ...
                "(results/bestDiameters.csv; L = 50 mm; diameters in µm). " + ...
                "To recompute, run make figures in a terminal in this " + ...
                "repository's folder (see the README), then reopen the Explorer.");
            app.BestTable = uitable(g);
            app.syncEnable();
        end

        function syncEnable(app)
            %SYNCENABLE Enable only the inputs that apply.
            app.ObjectDistanceField.Enable = ~app.InfinityCheck.Value;
            app.WavelengthField.Enable = app.SourceDrop.Value == "mono";
            if ~isempty(app.SceneDrop)          % the Render tab is built after the controls
                isImage = app.SceneDrop.Value == "image-file";
                app.ChooseImageButton.Enable = isImage;
                app.ImageRowsDrop.Enable = isImage;
            end
        end
    end
end

% -------------------------------------------------------------------------
% Layout helpers
% -------------------------------------------------------------------------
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
