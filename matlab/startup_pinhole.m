function startup_pinhole()
%STARTUP_PINHOLE Add ISETCam, optionally ISETFise, and this code to the MATLAB path.
%
%   startup_pinhole()
%
%   Where the dependencies are looked for:
%     ISETCam  - the folder in the environment variable ISETCAM_DIR if it is
%                set (the Makefile exports it from .env), otherwise
%                deps/isetcam/ in this repository, which `make deps` fills
%                with ISETCam at the pinned commit.  Required.
%     ISETFise - the folder in ISETFISE_DIR, only when that is set.  No code
%                in this repository calls it.
%
%   .env is never read here, and no other folder is tried, so an unpinned
%   copy of ISETCam is never used by accident.  The path is changed for the
%   current MATLAB session only; pathdef.m is never saved.
%
%   See also ieInit, pinholeExplorer.

matlabDir = fileparts(mfilename('fullpath'));    % <repo>/matlab
repoDir   = fileparts(matlabDir);                % <repo>

iset = getenv('ISETCAM_DIR');
if isempty(iset)
    iset = fullfile(repoDir, 'deps', 'isetcam');
end
if ~isfolder(iset)
    error('startup_pinhole:missingDependency', ...
        ['ISETCam not found at %s. Run "make deps" in the repository, ' ...
         'or set ISETCAM_DIR to an ISETCam checkout.'], iset);
end
addpath(stripHidden(genpath(iset)));

fise = getenv('ISETFISE_DIR');
if ~isempty(fise)
    if ~isfolder(fise)
        error('startup_pinhole:missingDependency', ...
            'ISETFISE_DIR is set, but %s is not a folder.', fise);
    end
    addpath(stripHidden(genpath(fise)));
end

addpath(matlabDir);
addpath(fullfile(matlabDir, 'tests'));
end

function p = stripHidden(p)
%STRIPHIDDEN Remove path entries that contain hidden (dot) folders.
parts = strsplit(p, pathsep);
keep  = ~contains(parts, [filesep '.']) & ~cellfun(@isempty, parts);
p = strjoin(parts(keep), pathsep);
end
