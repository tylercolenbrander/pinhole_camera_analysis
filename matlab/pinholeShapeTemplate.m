function files = pinholeShapeTemplate(folder)
%PINHOLESHAPETEMPLATE Write a blank shape template and an example shape.
%
%   files = pinholeShapeTemplate(folder)
%
%   Run by `make shape-template`.  Writes two 1024 x 1024 PNGs into folder:
%     template.png        - black, with the circle every opening must stay
%                           inside, and a center cross, both in dark gray.
%                           Dark gray counts as black (gray is rounded at
%                           50%), so you can paint white openings straight
%                           onto it and keep the guides.
%     example-keyhole.png - a keyhole: a round hole with a slot below it,
%                           a shape with no symmetry from top to bottom.
%
%   Input
%     folder - Where to write (created if missing)
%
%   Output
%     files  - The two paths (string array)
%
%   See also pinholeShapeCheck, pinhole.aperture.

arguments
    folder (1,1) string
end

n = 1024;
[c, r] = meshgrid(1:n);
x = (c - (n + 1)/2) / n;            % units of D, x right
y = ((n + 1)/2 - r) / n;            % y up
rho = hypot(x, y);

guide = 0.3;                        % dark gray: below 50%, so it reads as black
template = zeros(n);
template(abs(rho - 0.5 + 2/n) < 1.5/n) = guide;                 % the circle, just inside
template((abs(x) < 1/n | abs(y) < 1/n) & rho < 0.03) = guide;   % center cross

keyhole = double(hypot(x, y - 0.12) < 0.16 | (abs(x) < 0.06 + 0.3 * (0.05 - y) & ...
    y < 0.05 & y > -0.38));

if ~isfolder(folder)
    mkdir(folder);
end
files = [fullfile(folder, "template.png"), fullfile(folder, "example-keyhole.png")];
imwrite(template, files(1));
imwrite(keyhole, files(2));
fprintf('Wrote %s\n', files);
end
