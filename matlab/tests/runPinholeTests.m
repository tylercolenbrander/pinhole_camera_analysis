function results = runPinholeTests(nameFilter, options)
%RUNPINHOLETESTS Run the tests in matlab/tests and fail when any test fails.
%
%   results = runPinholeTests()
%   results = runPinholeTests(nameFilter)
%   results = runPinholeTests(nameFilter, GUI=true)
%
%   `make test` and `make test-gui` call this through `matlab -batch`.  It
%   throws an error when a test fails, so MATLAB exits non-zero and make
%   stops.  Assumes startup_pinhole has run.
%
%   Inputs
%     nameFilter - Optional test name pattern, e.g. "test_pinhole/*Airy*".
%                  Empty (the default) runs every test.
%     GUI        - false (default): every test except those tagged "GUI".
%                  true: only the tests tagged "GUI", which click real
%                  controls and need a visible desktop.
%
%   Output
%     results    - matlab.unittest.TestResult array
%
%   See also test_pinhole, test_app, test_app_gui.

arguments
    nameFilter (1,1) string = ""
    options.GUI (1,1) logical = false
end

import matlab.unittest.TestSuite
import matlab.unittest.selectors.HasTag

suite = TestSuite.fromFolder(fileparts(mfilename('fullpath')));
if options.GUI
    suite = suite.selectIf(HasTag("GUI"));
else
    suite = suite.selectIf(~HasTag("GUI"));
end
if nameFilter ~= ""
    suite = suite.selectIf("Name", nameFilter);
end
if isempty(suite)
    error('pinhole:tests:noneSelected', 'No tests match "%s".', nameFilter);
end

results = run(suite);
disp(table(results));
fprintf('tests: %d passed, %d failed, %d incomplete.\n', ...
    nnz([results.Passed]), nnz([results.Failed]), nnz([results.Incomplete]));
assertSuccess(results);
end
