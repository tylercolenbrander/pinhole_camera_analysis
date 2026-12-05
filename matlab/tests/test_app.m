classdef test_app < matlab.unittest.TestCase
    %TEST_APP Tests of the Pinhole Explorer, driven from code with the window hidden.
    %
    %   Run with:  make test TEST_NAME='test_app/*'
    %
    %   Each test sets controls, calls a button's method, and checks that
    %   what is plotted is exactly what pinhole.api returns for the same
    %   inputs.  That catches wiring errors between controls and backend,
    %   and any arithmetic (a unit conversion, a rescaling) in the frontend.
    %   Nothing here checks how the window looks.

    properties
        App
    end

    methods (TestMethodSetup)
        function openApp(tc)
            tc.App = pinhole.app.Explorer(Visible=false);
            tc.addTeardown(@delete, tc.App);
        end
    end

    methods (Test)
        function controlsUseBackendLimitsAndLists(tc)
            info = pinhole.api.init();
            a = tc.App;
            tc.verifyEqual(a.DiameterField.Limits, info.limits.Diameter_um);
            tc.verifyEqual(a.ImageDistanceField.Limits, info.limits.ImageDistance_mm);
            tc.verifyEqual(a.ObjectDistanceField.Limits, info.limits.ObjectDistance_m);
            tc.verifyEqual(a.WavelengthField.Limits, info.limits.Wavelength_nm);
            tc.verifyEqual(a.MediumIndexField.Limits, info.limits.MediumIndex);
            tc.verifyEqual(a.PupilSamplesField.Limits, info.limits.PupilSamples);
            tc.verifyEqual(a.SweepCountField.Limits, info.limits.NDiameters);
            tc.verifyEqual(a.DistanceMinField.Limits, info.limits.ObjectDistance_m);
            tc.verifyEqual(a.DistanceMaxField.Limits, info.limits.ObjectDistance_m);
            tc.verifyEqual(a.DistanceCountField.Limits, info.limits.NDistances);
            tc.verifyEqual(a.DistanceDiamMinField.Limits, info.limits.Diameter_um);
            tc.verifyEqual(a.DistanceDiamCountField.Limits, info.limits.NDiameters);
            tc.verifyEqual(a.FieldOfViewField.Limits, info.limits.FieldOfView_deg);
            tc.verifyEqual(string(a.SourceDrop.Items), info.limits.Sources);
            tc.verifyEqual(a.NPixelsDrop.ItemsData, info.limits.NPixels);
            tc.verifyEqual(string(a.ShapeDrop.Items), info.shapeLabels);   % shown
            tc.verifyEqual(a.ShapeDrop.ItemsData, info.shapes);             % passed on
            tc.verifyEqual(string(a.SceneDrop.Items), info.scenes);
            tc.verifyEqual(a.ImageRowsDrop.ItemsData, info.limits.ImageRows);
        end

        function shapeFilePlotsExactlyTheApiResult(tc)
            a = tc.App;
            folder = scratchFolder(tc);
            file = string(fullfile(folder, 'square.png'));
            m = false(128); m(40:89, 40:89) = true;    % a square, 50 of 128 pixels
            imwrite(m, file);
            a.ShapeDrop.Value = "mask-file";
            a.chooseShapeFile(file);
            a.computePsf();
            expected = pinhole.api.psfCase(Diameter_um=229, Shape="mask-file", ShapeFile=file);
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.ShapeFileLabel.Text, char(file));
            shape = findobj(a.ShapeAxes, 'Type', 'image');
            tc.verifyEqual(shape.CData, expected.shape.image);
            tc.verifyEqual(shape.XData, expected.shape.x_um);
            psf = findobj(a.PsfAxes, 'Type', 'image');
            tc.verifyEqual(psf.CData, expected.psf.image);
            tc.verifySubstring(string(a.MetricsText.Value{8}), sprintf("%.4g", expected.shape.openArea_um2));
        end

        function recomputingLeavesNoStaleLines(tc)
            % A second Compute replaces every line, hidden ones included.
            a = tc.App;
            a.computePsf();
            a.DiameterField.Value = 400;
            a.computePsf();
            lines = findall(a.MtfAxes, 'Type', 'constantline');
            tc.verifyNumElements(lines, 2);              % MTF = 0.5 and this MTF50
            tc.verifyNumElements(findall(a.MtfAxes, 'Type', 'line'), 3);
        end

        function shapeWithoutAFileExplains(tc)
            a = tc.App;
            a.ShapeDrop.Value = "mask-file";
            a.computePsf();
            tc.verifySubstring(a.LastError, "Choose a shape file");
            tc.verifyEmpty(findobj(a.ShapeAxes, 'Type', 'image'));
        end

        function renderUsesTheShape(tc)
            a = tc.App;
            a.ShapeDrop.Value = "slit-vertical";
            a.SceneDrop.Value = "star-pattern";
            a.renderScene();
            expected = pinhole.api.renderCase(Scene="star-pattern", Diameter_um=229, ...
                Shape="slit-vertical");
            tc.verifyEqual(a.LastError, "");
            img = findobj(a.RenderAxes, 'Type', 'image');
            tc.verifyEqual(img.CData, expected.image);
        end

        function psfPlotsExactlyTheApiResult(tc)
            a = tc.App;
            a.DiameterField.Value = 300;
            a.InfinityCheck.Value = false;
            a.ObjectDistanceField.Value = 1;
            a.WavelengthField.Value = 450;
            a.computePsf();

            expected = pinhole.api.psfCase(Diameter_um=300, ObjectDistance_m=1, ...
                Wavelength_nm=450);
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.LastPsf, expected);

            img = findobj(a.PsfAxes, 'Type', 'image');
            tc.verifyEqual(img.CData, expected.psf.image);
            tc.verifyEqual(img.XData([1 end]), expected.psf.x_um([1 end]));

            mtf = findobj(a.MtfAxes, 'Type', 'line', 'DisplayName', 'Average over orientations');
            tc.verifyEqual(mtf.XData, expected.mtf.freq_cyc_per_mm);
            tc.verifyEqual(mtf.YData, expected.mtf.values);
            alongX = findobj(a.MtfAxes, 'Type', 'line', 'DisplayName', 'Along x (vertical lines)');
            tc.verifyEqual(alongX.YData, expected.mtf.valuesX);
        end

        function waterIsPassedOnAsTyped(tc)
            % The medium index goes to the backend unchanged; rendering
            % refuses water and leaves no image beside the message.
            a = tc.App;
            a.MediumIndexField.Value = 1.34;
            a.computePsf();
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.LastPsf, pinhole.api.psfCase(Diameter_um=229, MediumIndex=1.34));
            tc.verifyEqual(a.LastTheory, pinhole.api.theoryCurves(MediumIndex=1.34));
            a.renderScene();
            tc.verifySubstring(a.LastError, "air only");
            tc.verifyEmpty(findobj(a.RenderAxes, 'Type', 'image'));
        end

        function theoryPlotsExactlyTheApiResult(tc)
            a = tc.App;
            a.SourceDrop.Value = "EE";
            a.computePsf();
            expected = pinhole.api.theoryCurves(ImageDistance_mm=50, ...
                ObjectDistance_m=Inf, Source="EE", Wavelength_nm=550);
            tc.verifyEqual(a.LastTheory, expected);
            lines = findobj(a.TheoryAxes, 'Type', 'line');
            blur = findobj(lines, 'DisplayName', 'Geometric blur');
            airy = findobj(lines, 'DisplayName', 'Airy diameter');
            tc.verifyEqual(blur.XData, expected.diameters_um);
            tc.verifyEqual(blur.YData, expected.geometricBlur_um);
            tc.verifyEqual(airy.YData, expected.airyDiameter_um);
            crossover = findobj(a.TheoryAxes, 'Type', 'constantline', ...
                '-regexp', 'DisplayName', '^9\.3\.3 crossover');
            tc.verifyEqual(crossover.Value, expected.crossover_um);
        end

        function sweepPlotsExactlyTheApiResult(tc)
            a = tc.App;
            a.SweepMinField.Value = 150;
            a.SweepMaxField.Value = 350;
            a.SweepCountField.Value = 5;
            a.runSweep();
            expected = pinhole.api.sweepCase(DiameterMin_um=150, DiameterMax_um=350, ...
                NDiameters=5);
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.LastSweep, expected);
            mtf = findobj(a.SweepMtfAxes, 'Type', 'line', 'DisplayName', 'MTF50');
            alongY = findobj(a.SweepMtfAxes, 'Type', 'line', 'DisplayName', 'MTF50 along y');
            tc.verifyEqual(alongY.YData, expected.mtf50y_cyc_per_mm);
            ee  = findobj(a.SweepEeAxes, 'Type', 'line');
            tc.verifyEqual(mtf.XData, expected.diameters_um);
            tc.verifyEqual(mtf.YData, expected.mtf50_cyc_per_mm);
            tc.verifyEqual(ee.YData, expected.ee50_um);
        end

        function distanceSweepPlotsAndOverlaysShapes(tc)
            % Each run adds its best-D curve (one per shape) until Clear.
            a = tc.App;
            a.DistanceMinField.Value = 0.2;
            a.DistanceMaxField.Value = 2;
            a.DistanceCountField.Value = 2;
            a.DistanceInfinityCheck.Value = false;
            a.DistanceDiamMinField.Value = 150;
            a.DistanceDiamMaxField.Value = 400;
            a.DistanceDiamCountField.Value = 5;
            a.runDistanceSweep();
            a.ShapeDrop.Value = "square";
            a.runDistanceSweep();
            args = {"ObjectDistanceMin_m", 0.2, "ObjectDistanceMax_m", 2, "NDistances", 2, ...
                "IncludeInfinity", false, "DiameterMin_um", 150, "DiameterMax_um", 400, ...
                "NDiameters", 5};
            circle = pinhole.api.bestVsDistanceCase(args{:});
            square = pinhole.api.bestVsDistanceCase(args{:}, "Shape", "square");
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.LastDistance, square);

            best = findobj(a.DistanceBestAxes, 'Type', 'line', 'Tag', 'best');
            tc.verifyNumElements(best, 2);
            c = findobj(best, 'DisplayName', circle.shape.description);
            s = findobj(best, 'DisplayName', square.shape.description);
            tc.verifyEqual(c.XData, circle.vergence_per_m);
            tc.verifyEqual(c.YData, circle.best.mtf50_um);
            tc.verifyEqual(s.YData, square.best.mtf50_um);
            ref = findobj(a.DistanceBestAxes, 'Type', 'line', 'Tag', 'crossover');
            tc.verifyNumElements(ref, 1);                % only the latest run's reference
            tc.verifyEqual(ref.YData, square.crossover_um);

            curves = findobj(a.DistanceMtfAxes, 'Type', 'line');
            tc.verifyNumElements(curves, 2);             % one per distance, latest run
            tc.verifyEqual(sortrows(vertcat(curves.YData)), ...
                sortrows(square.mtf50_cyc_per_mm));
            tc.verifyEqual(curves(1).XData, square.diameters_um);

            a.clearDistance();
            tc.verifyEmpty(findobj(a.DistanceBestAxes, 'Type', 'line'));
            tc.verifyEmpty(findobj(a.DistanceMtfAxes, 'Type', 'line'));
            tc.verifyEmpty(a.LastDistance);
        end

        function distanceSweepErrorClearsTheTab(tc)
            % No stale curves beside the error, earlier shapes' included.
            a = tc.App;
            plot(a.DistanceBestAxes, 1:3, 1:3, 'Tag', 'best');   % stands in for a past run
            a.DistanceCountField.Value = 10;
            a.DistanceDiamCountField.Value = 41;        % too many PSFs for the backend
            a.runDistanceSweep();
            tc.verifySubstring(a.LastError, "PSFs");
            tc.verifyEmpty(a.LastDistance);
            tc.verifyEmpty(findobj(a.DistanceBestAxes, 'Type', 'line'));
            tc.verifyEmpty(findobj(a.DistanceMtfAxes, 'Type', 'line'));
            tc.verifyEqual(a.DistanceButton.Enable, matlab.lang.OnOffSwitchState.on);
        end

        function renderPlotsExactlyTheApiResult(tc)
            a = tc.App;
            a.SceneDrop.Value = "star-pattern";
            a.renderScene();
            expected = pinhole.api.renderCase(Scene="star-pattern", Diameter_um=229);
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.LastRender.image, expected.image);
            img = findobj(a.RenderAxes, 'Type', 'image');
            tc.verifyEqual(img.CData, expected.image);
            tc.verifyEqual(img.XData, expected.imageX_mm);
            tc.verifyEqual(img.YData, expected.imageY_mm);
            tc.verifyEqual(a.OiWindowButton.Enable, matlab.lang.OnOffSwitchState.on);
        end

        function imageFileRenderPlotsExactlyTheApiResult(tc)
            a = tc.App;
            file = string(fullfile(isetRootPath, 'data', 'images', 'rgb', 'zebra.jpg'));
            a.SceneDrop.Value = "image-file";
            a.chooseImageFile(file);
            a.ImageRowsDrop.Value = 256;
            a.renderScene();
            expected = pinhole.api.renderCase(Scene="image-file", ImageFile=file, ...
                ImageRows=256, Diameter_um=229);
            tc.verifyEqual(a.LastError, "");
            tc.verifyEqual(a.ImageFileLabel.Text, char(file));
            scene = findobj(a.SceneAxes, 'Type', 'image');
            tc.verifyEqual(scene.CData, expected.sceneImage);
            img = findobj(a.RenderAxes, 'Type', 'image');
            tc.verifyEqual(img.CData, expected.image);
        end

        function imageSceneWithoutAFileExplains(tc)
            a = tc.App;
            a.SceneDrop.Value = "image-file";
            a.renderScene();
            tc.verifySubstring(a.LastError, "Choose an image file");
            tc.verifyEmpty(findobj(a.RenderAxes, 'Type', 'image'));
        end

        function errorClearsThePanelAndKeepsTheMessage(tc)
            a = tc.App;
            a.computePsf();
            tc.assertNotEmpty(findobj(a.PsfAxes, 'Type', 'image'));
            a.SourceDrop.Value = "EE";
            a.NPixelsDrop.Value = 2048;          % the backend refuses this for broadband
            a.computePsf();
            tc.verifySubstring(a.LastError, "Broadband light supports NPixels");
            tc.verifyEmpty(a.LastPsf);
            tc.verifyEmpty(findobj(a.PsfAxes, 'Type', 'image'));
            tc.verifyEqual(a.MetricsText.Value, {''});
            tc.verifyEqual(a.ComputeButton.Enable, matlab.lang.OnOffSwitchState.on);
        end

        function bestTableIsTheApiTable(tc)
            tc.verifyEqual(tc.App.BestTable.Data, pinhole.api.bestTable());
        end
    end
end
