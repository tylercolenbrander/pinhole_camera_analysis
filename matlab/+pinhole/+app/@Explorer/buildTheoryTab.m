function buildTheoryTab(app)
%BUILDTHEORYTAB The "Theory" tab: closed-form blur versus diameter.
%
%   app.buildTheoryTab()    (private; called by the constructor)
%
%   See also pinhole.app.Explorer, drawTheory.

t = uitab(app.Tabs, Title="Theory");
g = uigridlayout(t, [1 1]);
app.TheoryAxes = uiaxes(g);
end
