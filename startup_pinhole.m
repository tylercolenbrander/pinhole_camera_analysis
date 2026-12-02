function startup_pinhole()
%STARTUP_PINHOLE Add ISETCam, ISETFise and this repo to the MATLAB path.
%
%   startup_pinhole()
%
%   Assumes isetcam/ and isetfise/ are sibling folders of this repository.
%   The path is changed for the current MATLAB session only; pathdef.m is
%   never saved.
%
%   See also ieInit.

repoDir   = fileparts(mfilename('fullpath'));
parentDir = fileparts(repoDir);

deps = {'isetcam', 'isetfise'};
for ii = 1:numel(deps)
    depDir = fullfile(parentDir, deps{ii});
    if ~isfolder(depDir)
        error('startup_pinhole:missingDependency', ...
            'Expected %s next to this repository at %s.', deps{ii}, depDir);
    end
    % genpath, but skip .git and other hidden folders
    addpath(stripHidden(genpath(depDir)));
end

addpath(repoDir);
addpath(fullfile(repoDir, 'tests'));
end

function p = stripHidden(p)
%STRIPHIDDEN Remove path entries that contain hidden (dot) folders.
parts = strsplit(p, pathsep);
keep  = ~contains(parts, [filesep '.']) & ~cellfun(@isempty, parts);
p = strjoin(parts(keep), pathsep);
end
