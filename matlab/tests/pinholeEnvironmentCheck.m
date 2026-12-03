function pinholeEnvironmentCheck()
%PINHOLEENVIRONMENTCHECK Check the MATLAB release, toolboxes and ISETCam.
%
%   pinholeEnvironmentCheck()
%
%   `make matlab-check` calls this through `matlab -batch`, after
%   startup_pinhole.  Prints what it finds and throws an error when the
%   release or a required toolbox is missing, or ISETCam does not load.
%   (The ISETCam commit is checked by the Makefile, with git.)
%
%   See also startup_pinhole, ver.

required = "R2026b";
release  = "R" + string(version('-release'));
fprintf('MATLAB release: %s (project uses %s)\n', release, required);

v = ver;
fprintf('Installed products:\n');
fprintf('  %s %s\n', [string({v.Name}); string({v.Version})]);

problems = strings(0);
if release ~= required
    problems(end+1) = sprintf('MATLAB is %s, the project uses %s.', release, required);
end
if ~any(strcmp({v.Name}, 'Image Processing Toolbox'))
    problems(end+1) = 'The Image Processing Toolbox is not installed.';
elseif ~license('test', 'Image_Toolbox')
    problems(end+1) = 'The Image Processing Toolbox is installed but not licensed.';
end
if isempty(which('wvfCreate'))
    problems(end+1) = 'ISETCam did not load (wvfCreate not on the path).';
else
    fprintf('ISETCam loaded from %s\n', isetRootPath);
end

if isempty(problems)
    fprintf('matlab-check: OK.\n');
else
    error('pinhole:env:problems', 'matlab-check:\n  %s', strjoin(problems, newline + "  "));
end
end
