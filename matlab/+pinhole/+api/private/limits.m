function lim = limits()
%LIMITS The allowed range or choices for every pinhole.api input.
%
%   lim = limits()
%
%   The one place these numbers live.  The pinhole.api validators read
%   them, and pinhole.api.init returns them so the app's controls use the
%   same ranges.  Ranges are [min max] in the unit named by the field.
%
%   Output struct lim
%     Diameter_um        - Pinhole diameter for a PSF, sweep or render
%     TheoryDiameter_um  - Diameter range for the closed-form curves
%     ImageDistance_mm   - Pinhole-to-image distance L
%     ObjectDistance_m   - Object distance (Inf, at infinity, also allowed)
%     Wavelength_nm      - Wavelength for monochromatic light
%     MediumIndex        - Refractive index of the medium filling the light
%                          path (1 air, about 1.34 seawater)
%     PupilSamples       - Minimum samples across the pinhole
%     NDiameters         - Diameters in a sweep
%     NDistances         - Object distances in a best-vs-distance sweep
%                          (not counting infinity)
%     NPoints            - Diameters in the theory curves
%     FieldOfView_deg    - Angle the rendered scene subtends at the pinhole
%     NPixels            - Allowed grid sizes (choices)
%     Sources            - Allowed light sources (choices)
%     BroadbandMaxPixels - Largest grid for broadband light (13 wavelengths
%                          are held in memory)
%     BroadbandMaxDiameters - Most diameters in a broadband sweep (each
%                          costs 13 wavelengths)
%     DistanceMaxPsfs    - Most PSFs (distances x diameters) in a
%                          best-vs-distance sweep, monochromatic light
%     BroadbandMaxDistancePsfs - The same for broadband light (each PSF
%                          costs 13 wavelengths)
%     SweepMinRatio      - Smallest DiameterMax_um / DiameterMin_um, and
%                          ObjectDistanceMax_m / ObjectDistanceMin_m
%     ImageRows          - Rows a user's image is resized to (choices);
%                          more rows render more slowly
%     ImageFileExtensions - File types accepted for a user's image (choices,
%                          lower case, without the dot)
%     ShapeFileExtensions - File types accepted for a pinhole shape (choices;
%                          lossless only)
%     MinOpeningSamples  - Fewest pupil samples across a shape's narrowest
%                          opening
%     Radiance_lit       - Scene radiance (lit: log10 photons m^-2 s^-1
%                          sr^-1 nm^-1), also the surface radiance
%     NRadiances         - Light levels in a photon-noise sweep
%     Bandwidth_nm       - Band the receptor absorbs
%     ReceptorDiameter_um, IntegrationTime_ms, Efficiency - The receptor
%     Contrast, Threshold - Grating contrast C and detection threshold k
%     Depth_m            - Depth in the sea
%     Attenuation_per_m  - Diffuse attenuation coefficient Kd of seawater
%
%   See also pinhole.api.init.

lim.Diameter_um           = [5 5000];
lim.TheoryDiameter_um     = [1 10000];
lim.ImageDistance_mm      = [1 1000];
lim.ObjectDistance_m      = [0.02 1e6];
lim.Wavelength_nm         = [380 780];
lim.MediumIndex           = [1 1.6];
lim.PupilSamples          = [32 512];
lim.NDiameters            = [5 41];
lim.NDistances            = [2 10];
lim.NPoints               = [10 1000];
lim.FieldOfView_deg       = [1 40];
lim.NPixels               = [256 512 1024 2048];
lim.Sources               = ["mono" "EE" "tungsten" "D65"];
lim.BroadbandMaxPixels    = 1024;
lim.BroadbandMaxDiameters = 21;
lim.DistanceMaxPsfs       = 200;
lim.BroadbandMaxDistancePsfs = 60;
lim.SweepMinRatio         = 1.2;
lim.ImageRows             = [256 384 512 768];
lim.ImageFileExtensions   = ["jpg" "jpeg" "png" "tif" "tiff" "bmp" "gif"];
lim.ShapeFileExtensions   = ["png" "bmp" "tif" "tiff"];
lim.MinOpeningSamples     = 4;

% Photon noise (pinhole.api.photonCase)
lim.Radiance_lit          = [0 22];
lim.NRadiances            = [2 30];
lim.Bandwidth_nm          = [1 400];
lim.ReceptorDiameter_um   = [0.5 100];
lim.IntegrationTime_ms    = [1 2000];
lim.Efficiency            = [0.001 1];
lim.Contrast              = [0.001 1];
lim.Threshold             = [0.1 10];
lim.Depth_m               = [0 2000];
lim.Attenuation_per_m     = [0.005 1];
end
