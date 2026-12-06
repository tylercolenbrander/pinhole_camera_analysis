classdef (TestTags = {'GUI'}) test_app_gui < matlab.uitest.TestCase
    %TEST_APP_GUI Real clicks and typing in a visible Pinhole Explorer.
    %
    %   Run with:  make test-gui     (needs a desktop session; not in verify)
    %
    %   See also test_app.

    properties
        App
    end

    methods (TestMethodSetup)
        function openApp(tc)
            tc.App = pinholeExplorer();
            tc.addTeardown(@delete, tc.App);
        end
    end

    methods (Test)
        function typingAndClickingComputesThePsf(tc)
            a = tc.App;
            tc.type(a.DiameterField, 300);
            tc.press(a.ComputeButton);
            expected = pinhole.api.psfCase(Diameter_um=300);
            tc.verifyEqual(a.LastPsf, expected);
        end

        function openingTwiceReusesTheWindow(tc)
            again = pinholeExplorer();
            tc.verifySameHandle(again, tc.App);
        end

        function maskFileShapeEnablesChooseShape(tc)
            a = tc.App;
            tc.verifyFalse(logical(a.ChooseShapeButton.Enable));
            tc.choose(a.ShapeDrop, "Mask-file");     % the text shown, as a person picks it
            tc.verifyEqual(a.ShapeDrop.Value, "mask-file");   % the value passed on
            tc.verifyTrue(logical(a.ChooseShapeButton.Enable));
        end

        function imageSceneEnablesTheImageControls(tc)
            a = tc.App;
            tc.verifyFalse(logical(a.ChooseImageButton.Enable));
            tc.verifyFalse(logical(a.ImageRowsDrop.Enable));
            tc.choose(findobj(a.Tabs, 'Type', 'uitab', 'Title', 'Render'));
            tc.choose(a.SceneDrop, "image-file");
            tc.verifyTrue(logical(a.ChooseImageButton.Enable));
            tc.verifyTrue(logical(a.ImageRowsDrop.Enable));
        end

        function clickingClearEmptiesTheDistanceTab(tc)
            a = tc.App;
            tc.choose(findobj(a.Tabs, 'Type', 'uitab', 'Title', 'Best vs distance'));
            plot(a.DistanceBestAxes, 1:3, 1:3, 'Tag', 'best');   % stands in for a run
            tc.press(a.DistanceClearButton);
            tc.verifyEmpty(findobj(a.DistanceBestAxes, 'Type', 'line'));
        end

        function clickingNautilusSetsTheEye(tc)
            a = tc.App;
            tc.choose(findobj(a.Tabs, 'Type', 'uitab', 'Title', 'Light limit'));
            tc.press(a.NautilusButton);
            n = pinhole.api.init().nautilus;
            tc.verifyEqual(a.ImageDistanceField.Value, n.ImageDistance_mm);
            tc.verifyEqual(a.MediumIndexField.Value, n.MediumIndex);
        end

        function infinityCheckboxEnablesTheDistance(tc)
            a = tc.App;
            tc.verifyFalse(logical(a.ObjectDistanceField.Enable));
            tc.press(a.InfinityCheck);
            tc.verifyTrue(logical(a.ObjectDistanceField.Enable));
        end
    end
end
