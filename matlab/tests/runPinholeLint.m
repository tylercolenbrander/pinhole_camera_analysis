function runPinholeLint(folders)
%RUNPINHOLELINT Report MATLAB code issues and fail when there are any.
%
%   runPinholeLint(folders)
%
%   `make lint` calls this through `matlab -batch`.  It runs codeIssues on
%   the given folders (relative to the repository root), prints every issue,
%   and throws an error when there is at least one, so MATLAB exits non-zero.
%   An issue that is deliberate is suppressed on its own line with %#ok and
%   a comment saying why.
%
%   Input
%     folders - Folder names, e.g. ["matlab" "validation"]
%
%   See also codeIssues.

arguments
    folders (1,:) string {mustBeNonempty}
end

repoDir = fileparts(fileparts(fileparts(mfilename('fullpath'))));
paths   = fullfile(repoDir, folders);
issues  = codeIssues(paths);
found   = issues.Issues;

if isempty(found)
    fprintf('lint: no issues in %s.\n', strjoin(folders, ', '));
    return
end
disp(found(:, {'Location', 'Severity', 'Description', 'LineStart'}));
error('pinhole:lint:issues', 'lint: %d issue(s) found.', height(found));
end
