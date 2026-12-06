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
    %   Files (this class folder)
    %     Explorer.m          - properties, the buttons, inputs, errors
    %     buildControls.m     - the left-hand panel
    %     build<Tab>Tab.m     - the layout of each tab
    %     draw<Result>.m      - the drawing of each result
    %
    %   Public methods (one per button, also called by the tests)
    %     computePsf      - PSF, MTF, metrics and theory curves
    %     runSweep        - Metrics over a range of diameters
    %     runDistanceSweep - Best diameter at each of a range of object
    %                       distances (adds a curve per run)
    %     clearDistance   - Empty the "Best vs distance" tab
    %     runLightLimit   - Finest grating seen above photon noise, and the
    %                       best diameter, over a range of light levels
    %     useNautilus     - Set the inputs to the Nautilus eye
    %     renderScene     - A test scene imaged through the pinhole
    %     chooseShapeFile - The image for the "mask-file" shape
    %     chooseImageFile - The image for the "image-file" scene
    %     openInOiWindow  - The last rendering in ISETCam's oiWindow
    %
    %   The last result of each call is kept (LastPsf, LastTheory,
    %   LastSweep, LastDistance, LastLight, LastRender) and the last error
    %   message in LastError.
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
        MediumIndexField
        ShapeDrop
        ChooseShapeButton
        ShapeFileLabel
        NPixelsDrop
        PupilSamplesField
        ComputeButton
        ShapeFile   string = ""     % path chosen for the "mask-file" shape

        % Sweep inputs
        SweepMinField
        SweepMaxField
        SweepCountField
        SweepButton

        % Best-vs-distance inputs
        DistanceMinField
        DistanceMaxField
        DistanceCountField
        DistanceInfinityCheck
        DistanceDiamMinField
        DistanceDiamMaxField
        DistanceDiamCountField
        DistanceButton
        DistanceClearButton

        % Light-limit inputs
        LightDiamMinField
        LightDiamMaxField
        LightDiamCountField
        RadianceMinField
        RadianceMaxField
        RadianceCountField
        ReceptorField
        IntegrationField
        EfficiencyField
        BandwidthField
        ContrastField
        ThresholdField
        SurfaceRadianceField
        AttenuationField
        NautilusButton
        LightButton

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
        ShapeAxes
        MetricsText
        TheoryAxes
        SweepMtfAxes
        SweepEeAxes
        DistanceBestAxes
        DistanceMtfAxes
        LightAngleAxes
        LightBestAxes
        RenderAxes
        SceneAxes
        RenderText
        BestTable
        StatusLabel

        % Last results from pinhole.api, and the last error message
        LastPsf     struct = struct([])
        LastTheory  struct = struct([])
        LastSweep   struct = struct([])
        LastDistance struct = struct([])
        LastLight   struct = struct([])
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
            app.Tabs = uitabgroup(root);
            app.buildPsfTab();
            app.buildTheoryTab();
            app.buildSweepTab();
            app.buildDistanceTab();
            app.buildLightTab();
            app.buildRenderTab();
            app.buildBestTab();
            app.syncEnable();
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

        function runDistanceSweep(app)
            %RUNDISTANCESWEEP Best D at each object distance (pinhole.api.bestVsDistanceCase).
            %   Adds this run's best-D curve to the earlier ones; uses the
            %   image distance, light, shape and grid from the left panel.
            done = app.busy("Finding the best diameter at each distance (minutes) ...");  %#ok<NASGU>
            try
                args = [{"ObjectDistanceMin_m", app.DistanceMinField.Value, ...
                    "ObjectDistanceMax_m", app.DistanceMaxField.Value, ...
                    "NDistances", app.DistanceCountField.Value, ...
                    "IncludeInfinity", app.DistanceInfinityCheck.Value, ...
                    "DiameterMin_um", app.DistanceDiamMinField.Value, ...
                    "DiameterMax_um", app.DistanceDiamMaxField.Value, ...
                    "NDiameters", app.DistanceDiamCountField.Value, ...
                    "ImageDistance_mm", app.ImageDistanceField.Value, ...
                    "MediumIndex", app.MediumIndexField.Value}, ...
                    app.lightInputs, app.gridInputs];
                result = pinhole.api.bestVsDistanceCase(args{:});
            catch err
                app.clearDistance();
                app.fail(err);
                return
            end
            app.LastDistance = result;
            app.LastError = "";
            app.drawDistance(result);
            app.StatusLabel.Text = strtrim("Best vs distance finished. " + result.message);
        end

        function clearDistance(app)
            %CLEARDISTANCE Empty the "Best vs distance" tab, earlier shapes included.
            cla(app.DistanceBestAxes); cla(app.DistanceMtfAxes);
            legend(app.DistanceBestAxes, 'off'); legend(app.DistanceMtfAxes, 'off');
            app.LastDistance = struct([]);
        end

        function runLightLimit(app)
            %RUNLIGHTLIMIT Finest visible grating vs diameter and light (pinhole.api.photonCase).
            %   Uses the image and object distance, wavelength, medium,
            %   shape and pupil samples from the left panel.
            done = app.busy("Finding the finest grating at each light level ...");  %#ok<NASGU>
            try
                args = [{"DiameterMin_um", app.LightDiamMinField.Value, ...
                    "DiameterMax_um", app.LightDiamMaxField.Value, ...
                    "NDiameters", app.LightDiamCountField.Value, ...
                    "RadianceMin_lit", app.RadianceMinField.Value, ...
                    "RadianceMax_lit", app.RadianceMaxField.Value, ...
                    "NRadiances", app.RadianceCountField.Value, ...
                    "Wavelength_nm", app.WavelengthField.Value, ...
                    "Shape", app.ShapeDrop.Value, ...
                    "ShapeFile", app.ShapeFile, ...
                    "PupilSamples", app.PupilSamplesField.Value, ...
                    "ReceptorDiameter_um", app.ReceptorField.Value, ...
                    "IntegrationTime_ms", app.IntegrationField.Value, ...
                    "Efficiency", app.EfficiencyField.Value, ...
                    "Bandwidth_nm", app.BandwidthField.Value, ...
                    "Contrast", app.ContrastField.Value, ...
                    "Threshold", app.ThresholdField.Value, ...
                    "SurfaceRadiance_lit", app.SurfaceRadianceField.Value, ...
                    "Attenuation_per_m", app.AttenuationField.Value}, ...
                    app.geometryInputs];
                result = pinhole.api.photonCase(args{:});
            catch err
                app.clearLight();
                app.fail(err);
                return
            end
            app.LastLight = result;
            app.LastError = "";
            app.drawLight(result);
            app.StatusLabel.Text = "Light limit finished.";
        end

        function useNautilus(app)
            %USENAUTILUS Set the inputs to the Nautilus eye (pinhole.api.init().nautilus).
            %   Image distance, monochromatic light at its pigment's peak,
            %   object at infinity, seawater, and the receptor and water
            %   values of the "Light limit" tab, as the backend gives them.
            n = app.Info.nautilus;
            app.ImageDistanceField.Value = n.ImageDistance_mm;
            app.InfinityCheck.Value = true;
            app.SourceDrop.Value = "mono";
            app.WavelengthField.Value = n.Wavelength_nm;
            app.MediumIndexField.Value = n.MediumIndex;
            app.ReceptorField.Value = n.ReceptorDiameter_um;
            app.IntegrationField.Value = n.IntegrationTime_ms;
            app.EfficiencyField.Value = n.Efficiency;
            app.BandwidthField.Value = n.Bandwidth_nm;
            app.SurfaceRadianceField.Value = n.SurfaceRadiance_lit;
            app.AttenuationField.Value = n.Attenuation_per_m;
            app.syncEnable();
            app.StatusLabel.Text = "Nautilus values set (some are provisional; see the README).";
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
                    "Shape", app.ShapeDrop.Value, ...
                    "ShapeFile", app.ShapeFile}, app.geometryInputs];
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

        function chooseShapeFile(app, file)
            %CHOOSESHAPEFILE Pick the black-and-white image for the "mask-file" shape.
            %   app.chooseShapeFile()      opens a file dialog
            %   app.chooseShapeFile(file)  uses the given path (tests)
            %   The path is passed to pinhole.api unchanged, which checks it.
            arguments
                app
                file (1,1) string = missing
            end
            file = app.pickFile(file, app.Info.limits.ShapeFileExtensions, ...
                'Shape images', 'Choose a black-and-white pinhole shape');
            if ~ismissing(file)
                app.ShapeFile = file;
                app.ShapeFileLabel.Text = char(file);
                app.ShapeFileLabel.Tooltip = char(file);
            end
        end

        function chooseImageFile(app, file)
            %CHOOSEIMAGEFILE Pick the image for the "image-file" scene.
            %   app.chooseImageFile()      opens a file dialog
            %   app.chooseImageFile(file)  uses the given path (tests)
            %   The path is passed to pinhole.api.renderCase unchanged.
            arguments
                app
                file (1,1) string = missing
            end
            file = app.pickFile(file, app.Info.limits.ImageFileExtensions, ...
                'Images', 'Choose an image to render');
            if ~ismissing(file)
                app.ImageFile = file;
                app.ImageFileLabel.Text = char(file);
                app.ImageFileLabel.Tooltip = char(file);
            end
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

    % Layout and drawing, one file each (see the help above)
    methods (Access = private)
        buildControls(app, parent)
        buildPsfTab(app)
        buildTheoryTab(app)
        buildSweepTab(app)
        buildDistanceTab(app)
        buildLightTab(app)
        buildRenderTab(app)
        buildBestTab(app)
        drawPsf(app, r)
        drawTheory(app, r)
        drawSweep(app, r)
        drawDistance(app, r)
        drawLight(app, r)
        drawRender(app, r)
    end

    % ---------------------------------------------------------------------
    % Inputs: control values, passed on unchanged
    % ---------------------------------------------------------------------
    methods (Access = private)
        function args = geometryInputs(app)
            %GEOMETRYINPUTS Image and object distance and the medium, as typed.
            if app.InfinityCheck.Value
                objectDistance = Inf;     % "at infinity" is the input itself
            else
                objectDistance = app.ObjectDistanceField.Value;
            end
            args = {"ImageDistance_mm", app.ImageDistanceField.Value, ...
                "ObjectDistance_m", objectDistance, ...
                "MediumIndex", app.MediumIndexField.Value};
        end

        function args = lightInputs(app)
            %LIGHTINPUTS Source and wavelength, as chosen.
            args = {"Source", app.SourceDrop.Value, ...
                "Wavelength_nm", app.WavelengthField.Value};
        end

        function args = gridInputs(app)
            %GRIDINPUTS Shape and sampling, as chosen.
            args = {"Shape", app.ShapeDrop.Value, ...
                "ShapeFile", app.ShapeFile, ...
                "NPixels", app.NPixelsDrop.Value, ...
                "PupilSamples", app.PupilSamplesField.Value};
        end

        function args = psfInputs(app)
            %PSFINPUTS Everything pinhole.api.psfCase takes.
            args = [{"Diameter_um", app.DiameterField.Value}, ...
                app.geometryInputs, app.lightInputs, app.gridInputs];
        end

        function file = pickFile(app, file, extensions, kind, prompt)
            %PICKFILE The given file, or one chosen in a dialog (missing if cancelled).
            if ~ismissing(file)
                return
            end
            patterns = strjoin("*." + extensions, ";");
            [name, folder] = uigetfile({char(patterns), kind}, prompt);
            figure(app.Figure);                 % the dialog takes the focus
            if isequal(name, 0)
                return                          % cancelled: file stays missing
            end
            file = string(fullfile(folder, name));
        end
    end

    % ---------------------------------------------------------------------
    % Shared by the tabs: reference lines, the table, errors, busy state
    % ---------------------------------------------------------------------
    methods (Access = private)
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

        function showBestTable(app)
            %SHOWBESTTABLE The precomputed table, or why it is missing.
            try
                app.BestTable.Data = pinhole.api.bestTable();
            catch err
                app.BestTable.Data = table(string(err.message), VariableNames="Message");
            end
        end

        function clearPsf(app)
            %CLEARPSF Empty the PSF and theory panels after a failed calculation.
            cla(app.PsfAxes); cla(app.MtfAxes); cla(app.ShapeAxes); cla(app.TheoryAxes);
            legend(app.MtfAxes, 'off');
            app.MetricsText.Value = "";
            app.LastPsf = struct([]); app.LastTheory = struct([]);
        end

        function clearSweep(app)
            %CLEARSWEEP Empty the sweep panels after a failed calculation.
            cla(app.SweepMtfAxes); cla(app.SweepEeAxes);
            app.LastSweep = struct([]);
        end

        function clearLight(app)
            %CLEARLIGHT Empty the light-limit panels after a failed calculation.
            cla(app.LightAngleAxes); cla(app.LightBestAxes);
            legend(app.LightAngleAxes, 'off'); legend(app.LightBestAxes, 'off');
            app.LastLight = struct([]);
        end

        function clearRender(app)
            %CLEARRENDER Empty the render panels after a failed calculation.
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
            buttons = [app.ComputeButton app.SweepButton app.DistanceButton ...
                app.DistanceClearButton app.LightButton app.NautilusButton app.RenderButton];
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

        function syncEnable(app)
            %SYNCENABLE Enable only the inputs that apply.
            app.ObjectDistanceField.Enable = ~app.InfinityCheck.Value;
            app.WavelengthField.Enable = app.SourceDrop.Value == "mono";
            app.ChooseShapeButton.Enable = app.ShapeDrop.Value == "mask-file";
            if ~isempty(app.SceneDrop)          % the Render tab is built after the controls
                isImage = app.SceneDrop.Value == "image-file";
                app.ChooseImageButton.Enable = isImage;
                app.ImageRowsDrop.Enable = isImage;
            end
        end
    end
end
