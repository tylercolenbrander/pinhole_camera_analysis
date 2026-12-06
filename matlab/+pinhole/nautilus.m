function p = nautilus()
%NAUTILUS The eye of Nautilus pompilius: values from the literature, in SI.
%
%   p = pinhole.nautilus()
%
%   The one place these values live.  The analysis script s_nautilus and
%   pinhole.api.init (the app's defaults) both read them.  Values marked
%   provisional have no Nautilus measurement behind them; they are
%   reasonable placeholders, listed in p.provisional.  Most of them only
%   scale the photon count, so an error in one moves the results along
%   the light axis without changing their shape (see pinhole.photonLimit).
%
%   Output struct p
%     imageDistance   - Pupil to retina, 8.7e-3 m (range 8.0-9.1 mm; four
%                       eyes). Muntz & Raj 1984, J Exp Biol 109:253.
%     pupilRange      - Pupil diameter range, [0.4 2.8]e-3 m, with light
%                       level. Land (Britannica, "Photoreception"). The
%                       pupil is oval, about 2:1 (Muntz & Raj 1984 model
%                       pupils 1x0.4 to 2.8x1.7 mm): see the "oval" shape.
%     mediumIndex     - 1.34: seawater fills the open eye.
%     wavelength      - 465 nm, peak of its one visual pigment (rhodopsin).
%                       Hara et al. 1995, Zool Sci 12:195.
%     rhabdomLength   - Receptor length, 360e-6 m (three retinas, 345-375
%                       um). Muntz & Raj 1984.
%     absorptionCoefficient - Of rhabdom, 0.005e6 per m (0.005 per um).
%                       Warrant & Nilsson 1998, Vision Res 38:195, as cited.
%     transduction    - Fraction of absorbed photons that give a response,
%                       0.5. Provisional.
%     efficiency      - (1 - exp(-absorptionCoefficient*rhabdomLength)) *
%                       transduction, about 0.42.
%     receptorDiameter - 5e-6 m. Provisional: not found (Muntz & Wentworth
%                       1987, Biol Bull 173, may give it).
%     integrationTime - 0.05 s. Provisional: no Nautilus measurement found.
%     bandwidth       - Width of the band the pigment absorbs, 100 nm, to
%                       turn lit (per nm) into photons. Provisional.
%     surfaceLit      - Blue radiance just below the sea surface by day,
%                       17.5 lit. Provisional (sunlit scenes are about 18
%                       lit; Nilsson & Smolka 2021, J R Soc Interface).
%     attenuation     - Kd for blue light in clear ocean water, 0.025 per m.
%                       Provisional (clearest water is about 0.02-0.03).
%     daytimeDepths   - Daytime depth ranges (m), one per row: [160 225]
%                       resting and [489 700] foraging. Dunstan et al.
%                       2011, PLoS ONE 6:e16311 (Osprey Reef).
%     measuredAcuity  - Minimum separable angle, [5.5 11.25] degrees,
%                       optomotor drum at 17 cd/m^2. Muntz & Raj 1984.
%     provisional     - Names of the provisional fields
%
%   See also pinhole.photonLimit, pinhole.depthRadiance, s_nautilus.

p.imageDistance         = 8.7e-3;
p.pupilRange            = [0.4e-3 2.8e-3];
p.mediumIndex           = 1.34;
p.wavelength            = 465;
p.rhabdomLength         = 360e-6;
p.absorptionCoefficient = 0.005e6;
p.transduction          = 0.5;
p.efficiency            = (1 - exp(-p.absorptionCoefficient * p.rhabdomLength)) * p.transduction;
p.receptorDiameter      = 5e-6;
p.integrationTime       = 0.05;
p.bandwidth             = 100;
p.surfaceLit            = 17.5;
p.attenuation           = 0.025;
p.daytimeDepths         = [160 225; 489 700];
p.measuredAcuity        = [5.5 11.25];
p.provisional = ["transduction" "receptorDiameter" "integrationTime" "bandwidth" ...
    "surfaceLit" "attenuation"];
end
