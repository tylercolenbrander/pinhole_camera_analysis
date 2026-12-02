function s = plotStyle()
%PLOTSTYLE Shared colors and marks for the pinhole figures.
%
%   s = pinhole.plotStyle()
%
%   Fields
%     series   - 5x3 categorical colors, fixed order (object distances)
%     markers  - Marker per series, so identity never relies on color alone
%     wave     - containers.Map from wavelength (nm) to a color
%     ref      - Gray for reference (theory) lines
%     text     - Text/axis color
%     lineWidth, markerSize
%
%   Colors follow a colorblind-validated categorical order (blue, orange,
%   aqua, yellow, magenta).  Wavelength colors reuse the palette's blue,
%   green and red so that 450/550/650 nm read as blue/green/red.

hex = @(h) sscanf(h(2:end), '%2x%2x%2x', [1 3]) / 255;

s.series  = [hex('#257de0'); hex('#f47230'); hex('#00b894'); ...
             hex('#f2a600'); hex('#ee7fac')];
s.markers = {'o', 's', '^', 'd', 'v'};
s.wave    = containers.Map([450 550 650], ...
            {hex('#257de0'), hex('#008a17'), hex('#ec4647')});
s.ref     = [0.45 0.45 0.45];
s.text    = [0.10 0.10 0.10];
s.lineWidth  = 2;
s.markerSize = 8;
end
