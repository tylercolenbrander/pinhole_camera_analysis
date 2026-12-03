function s = shapeDisplay(ap, diameterUm)
%SHAPEDISPLAY A pinhole.aperture struct in display units, ready to plot.
%
%   s = shapeDisplay(ap, diameterUm)
%
%   Inputs
%     ap         - Output of pinhole.aperture
%     diameterUm - Pinhole size D (um), the diameter of the enclosing
%                  circle; NaN when there is no single size (a sweep)
%
%   Output struct s
%     description          - Shape name, or the file name
%     image                - The shape, at most 256 x 256, values in [0,1]
%                            (box-averaged, so edges are gray), row 1 at the
%                            top, as seen from behind the pinhole
%     x_um                 - [first last] extent of image on both axes (um)
%     openFraction         - Open area / D^2
%     openArea_um2         - Open area (um^2)
%     equalAreaDiameter_um - Diameter of the circle with the same area (um)
%     minOpening_um        - Width of the narrowest opening (um)
%     circleX_um, circleY_um - The enclosing circle of diameter D (um), as
%                            a closed line to draw over image
%
%   See also pinhole.aperture.

n = size(ap.mask, 1);
f = max(1, ceil(n / 256));
img = double(ap.mask);
if f > 1
    m = floor(n / f) * f;                   % trim to a multiple of f, then box-average
    img = squeeze(mean(mean(reshape(img(1:m, 1:m), f, m/f, f, m/f), 1), 3));
end
s.description          = string(ap.description);
s.image                = img;
s.x_um                 = [-1 1] * diameterUm / 2;
s.openFraction         = ap.openFraction;
s.openArea_um2         = ap.openFraction * diameterUm^2;
s.equalAreaDiameter_um = sqrt(4 * s.openArea_um2 / pi);
s.minOpening_um        = ap.minWidthFraction * diameterUm;
theta = linspace(0, 2*pi, 181);
s.circleX_um = diameterUm / 2 * cos(theta);
s.circleY_um = diameterUm / 2 * sin(theta);
end
