function T = bestTable()
%BESTTABLE The precomputed best-diameter table from the full sweep.
%
%   T = pinhole.api.bestTable()
%
%   Reads results/bestDiameters.csv, written by s_pinholeSweep (about 9
%   minutes to recompute).  Column names carry their units.
%
%   Output table T, one row per object distance and spectrum:
%     dObj_m (Inf at infinity), spectrum (string), bestMTF50_um,
%     bestEE50_um, bestAxial_um, crossover_um, rayleigh_um, fresnelZone_um
%
%   Errors: pinhole:api:missingResults when the file does not exist.
%
%   See also s_pinholeSweep, pinhole.findBest.

repoDir = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
file = fullfile(repoDir, 'results', 'bestDiameters.csv');
if ~isfile(file)
    error('pinhole:api:missingResults', ...
        'results/bestDiameters.csv not found. Run "make figures" to compute it.');
end
T = readtable(file, TextType="string");
end
