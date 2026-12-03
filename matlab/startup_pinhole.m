function startup_pinhole()
%STARTUP_PINHOLE Add ISETCam, ISETFise (optional) and this code to the MATLAB path.
%
%   startup_pinhole()
%
%   Where the dependencies are looked for:
%     ISETCam  - the folder in the environment variable ISETCAM_DIR if it is
%                set (the container sets it), otherwise isetcam/ next to
%                this repository.  Required.
%     ISETFise - ISETFISE_DIR if set, otherwise isetfise/ next to this
%                repository.  Optional: the +pinhole package does not use
%                it, so it is added only when found.
%
%   The path is changed for the current MATLAB session only; pathdef.m is
%   never saved.
%
%   See also ieInit.

matlabDir = fileparts(mfilename('fullpath'));    % <repo>/matlab
repoDir   = fileparts(matlabDir);                % <repo>
parentDir = fileparts(repoDir);                  % folder holding the repo

iset = depFolder('ISETCAM_DIR', fullfile(parentDir, 'isetcam'));
if ~isfolder(iset)
    error('startup_pinhole:missingDependency', ...
        'ISETCam not found at %s. Clone it there or set ISETCAM_DIR.', iset);
end
addpath(stripHidden(genpath(iset)));

fise = depFolder('ISETFISE_DIR', fullfile(parentDir, 'isetfise'));
if isfolder(fise)
    addpath(stripHidden(genpath(fise)));
end

addpath(matlabDir);
addpath(fullfile(matlabDir, 'tests'));
end

function d = depFolder(envName, default)
%DEPFOLDER Folder from an environment variable, or the default.
d = getenv(envName);
if isempty(d), d = default; end
end

function p = stripHidden(p)
%STRIPHIDDEN Remove path entries that contain hidden (dot) folders.
parts = strsplit(p, pathsep);
keep  = ~contains(parts, [filesep '.']) & ~cellfun(@isempty, parts);
p = strjoin(parts(keep), pathsep);
end
