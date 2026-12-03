function p = pinholeParameters()
%PINHOLEPARAMETERS The parameters of the analysis scripts, in one place.
%
%   p = pinholeParameters()
%
%   s_pinholeTheory, s_pinholeSweep and s_pinholeRender all read their
%   parameters from here, so a change is made once.  Edit the values in
%   the "Parameters" section below; the README lists the rules they must
%   follow.  The pinhole shape is not edited here: it comes from
%   `make figures SHAPE=... SHAPE_FILE=...` (environment variables
%   PINHOLE_SHAPE and PINHOLE_SHAPE_FILE), and is the circle by default.
%
%   Output struct p (lengths in m, wavelengths in nm)
%     L            - Pinhole-to-image distance
%     sweepD       - Pinhole diameters D for the sweep (enclosing circle)
%     dObj         - Object distances for the sweep (Inf = at infinity)
%     monoWaves    - Single wavelengths reported by the sweep
%     sources      - White-light spectra for the sweep (cell array)
%     theoryD      - Diameters for the closed-form curves
%     theoryWave   - Wavelength for the closed-form curves
%     renderDObj   - Object distance for the renderings (one of dObj)
%     renderFov    - Field of view of the rendered scenes (degrees)
%     pupilSamples - Minimum samples across the pinhole
%     shape        - Pinhole shape, one of pinhole.aperture("list")
%     shapeFile    - Its image for "mask-file" (absolute path), else ""
%     aperture     - The pinhole.aperture struct for that shape
%     tag          - Added to output file names: "" for the circle,
%                    "-<shape>" or "-<file name>" otherwise, so results
%                    for different shapes never overwrite each other
%
%   Errors: pinholeParameters:rules (a parameter breaks a rule),
%   pinholeParameters:shapeFile, and pinhole:aperture:* for a bad shape.
%
%   See also s_pinholeSweep, s_pinholeTheory, s_pinholeRender, pinhole.aperture.

%% Parameters
p.L          = 0.050;                                       % m
p.sweepD     = logspace(log10(50e-6), log10(1500e-6), 40);  % m: 50 um to 1.5 mm, 40 values
p.dObj       = [0.1 0.25 0.5 1 Inf];                        % m
p.monoWaves  = [450 550 650];                               % nm
p.sources    = {'EE', 'tungsten'};
p.theoryD    = logspace(log10(30e-6), log10(3e-3), 200);    % m
p.theoryWave = 550;                                         % nm
p.renderDObj = 1;                                           % m
p.renderFov  = 16;                                          % degrees
p.pupilSamples = 128;

%% Rules the figures and scripts rely on
mustFollow(ismember(550, p.monoWaves), 'monoWaves must include 550.');
mustFollow(all(ismember(p.monoWaves, 400:25:700)), ...
    'Each of monoWaves must be a multiple of 25 between 400 and 700.');
mustFollow(strcmp(p.sources{1}, 'EE'), 'sources must start with ''EE''.');
mustFollow(numel(p.dObj) <= 5, 'dObj can have at most 5 distances.');
mustFollow(ismember(p.renderDObj, p.dObj), 'renderDObj must be one of dObj.');

%% Shape, from make figures SHAPE=... SHAPE_FILE=...
repoDir = fileparts(fileparts(mfilename('fullpath')));
p.shape = string(getenv('PINHOLE_SHAPE'));
p.shapeFile = string(getenv('PINHOLE_SHAPE_FILE'));
if p.shapeFile ~= ""
    if ~isfile(p.shapeFile)
        p.shapeFile = string(fullfile(repoDir, p.shapeFile));   % relative to the repository
    end
    if ~isfile(p.shapeFile)
        error('pinholeParameters:shapeFile', 'SHAPE_FILE not found: %s', ...
            getenv('PINHOLE_SHAPE_FILE'));
    end
    if p.shape == ""
        p.shape = "mask-file";
    end
end
if p.shape == ""
    p.shape = "circle";
end
p.aperture = pinhole.aperture(p.shape, File=p.shapeFile);
samples = p.aperture.minWidthFraction * p.pupilSamples;
mustFollow(samples >= 4, sprintf(['The narrowest opening of the shape is only %.1f samples ' ...
    'wide; raise pupilSamples in pinholeParameters.m to at least %d.'], ...
    samples, ceil(4 / p.aperture.minWidthFraction)));

switch p.shape
    case "circle"
        p.tag = "";
    case "mask-file"
        [~, base] = fileparts(p.shapeFile);
        p.tag = "-" + regexprep(base, '[^A-Za-z0-9_-]', '_');
    otherwise
        p.tag = "-" + p.shape;
end
end

function mustFollow(ok, message)
%MUSTFOLLOW Stop with a message when a parameter breaks a rule.
if ~ok
    error('pinholeParameters:rules', 'pinholeParameters.m: %s', message);
end
end
