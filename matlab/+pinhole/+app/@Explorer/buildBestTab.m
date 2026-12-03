function buildBestTab(app)
%BUILDBESTTAB The "Best diameters" tab: the precomputed table and its source.
%
%   app.buildBestTab()    (private; called by the constructor)
%
%   See also pinhole.app.Explorer, pinhole.api.bestTable.

t = uitab(app.Tabs, Title="Best diameters");
g = uigridlayout(t, [2 1], RowHeight={'fit', '1x'});
uilabel(g, WordWrap="on", Text="Precomputed by s_pinholeSweep for the circular " + ...
    "pinhole (results/bestDiameters.csv; diameters in µm, L in mm). To recompute, " + ...
    "run make figures in a terminal in this repository's folder (see the README), " + ...
    "then reopen the Explorer. Tables for other shapes are written next to it.");
app.BestTable = uitable(g);
end
