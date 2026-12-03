function drawRender(app, r)
%DRAWRENDER The rendered image on the image plane, the scene, and notes.
%
%   app.drawRender(r)    (private)
%
%   Input
%     r - Output of pinhole.api.renderCase, plotted unchanged
%
%   See also pinhole.api.renderCase, buildRenderTab.

image(app.RenderAxes, 'XData', r.imageX_mm, 'YData', r.imageY_mm, 'CData', r.image);
axis(app.RenderAxes, 'image');
app.RenderAxes.YDir = 'reverse';
xlabel(app.RenderAxes, 'x on the image plane (mm)');
ylabel(app.RenderAxes, 'y (mm)');
title(app.RenderAxes, "Through the pinhole (" + r.shape.description + ")", ...
    'Interpreter', 'none');

image(app.SceneAxes, r.sceneImage);
axis(app.SceneAxes, 'image', 'off');
title(app.SceneAxes, 'Scene, no blur');

if isfinite(r.sceneWidth_m)
    sceneWidth = sprintf("Scene width at the object: %.4g m", r.sceneWidth_m);
else
    sceneWidth = "Object at infinity";
end
lines = [r.description
    sprintf("Image width on the film: %.4g mm", r.imageWidth_mm)
    sceneWidth];
if isfinite(r.edgeMTF50_cyc_per_mm)
    lines(end+1) = sprintf("MTF50: slanted edge %.4g, white-light PSF %.4g cyc/mm", ...
        r.edgeMTF50_cyc_per_mm, r.psfMTF50_cyc_per_mm);
end
app.RenderText.Value = [lines; r.notes(:)];
end
