function fname = saveFigure(fig, name)
%SAVEFIGURE Export a figure as a PNG in this repository's figures/ folder.
%
%   fname = pinhole.saveFigure(fig, name)
%
%   Inputs
%     fig  - Figure handle
%     name - File name without extension, e.g. 'pinhole-mtf50-vs-diameter'
%
%   Output
%     fname - Full path of the written file
%
%   Figures are written inside the repository (not to fiseBookPath) so the
%   analysis never writes outside it.  Copy them into the book by hand.

arguments
    fig  (1,1) matlab.ui.Figure
    name (1,:) char {mustBeValidVariableNameish}
end

repoDir = fileparts(fileparts(fileparts(mfilename('fullpath'))));   % repository root
outDir  = fullfile(repoDir, 'figures');
if ~isfolder(outDir), mkdir(outDir); end
fname = fullfile(outDir, [name '.png']);
% Book figures are always light, whatever the desktop/system theme.
if isprop(fig, 'Theme'), fig.Theme = 'light'; end
exportgraphics(fig, fname, 'Resolution', 200);
end

function mustBeValidVariableNameish(name)
%MUSTBEVALIDVARIABLENAMEISH Allow letters, digits, '-' and '_' only.
if isempty(regexp(name, '^[A-Za-z0-9_-]+$', 'once'))
    error('pinhole:saveFigure:badName', ...
        'Figure name may contain only letters, digits, ''-'' and ''_''.');
end
end
