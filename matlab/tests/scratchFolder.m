function folder = scratchFolder(tc)
%SCRATCHFOLDER A new, empty folder inside the repository, removed after the test.
%
%   folder = scratchFolder(tc)
%
%   For tests that need to write files (test images, broken files).  The
%   folder is under <repo>/.test_tmp/, which is gitignored and removed by
%   make clean, because nothing may be written outside the repository
%   (MATLAB's own tempdir is outside it).
%
%   Inputs
%     tc     - The running matlab.unittest test case; the folder is removed
%              when the test finishes
%
%   Outputs
%     folder - Absolute path of the new folder (char)
%
%   See also tempname, matlab.unittest.TestCase/addTeardown.

repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));   % matlab/tests -> repo
folder = tempname(fullfile(repo, '.test_tmp'));
mkdir(folder);
tc.addTeardown(@() rmdir(folder, 's'));
end
