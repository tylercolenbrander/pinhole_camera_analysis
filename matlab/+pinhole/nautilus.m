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
%     typicalPupil    - 1e-3 m, "fairly typical" (Muntz & Raj 1984, p. 260,
%                       citing Hurley, Lange & Hartline 1978).
%     mediumIndex     - 1.34: seawater fills the open eye.
%     wavelength      - 465 nm, peak of its one visual pigment (rhodopsin).
%                       Hara et al. 1995, Zool Sci 12:195.
%     rhabdomLength   - Receptor length, 360e-6 m (three retinas, 345-375
%                       um). Muntz & Raj 1984.
%     absorptionCoefficient - Of rhabdom, 0.005e6 per m (0.005 per um).
%                       Warrant & Nilsson 1998, Vision Res 38:195, as cited.
%     transduction    - Fraction of absorbed photons that give a response,
%                       0.5. Provisional: the value usually assumed for
%                       invertebrates (Warrant 1999, as cited); locust is
%                       about 0.6, and in dim light it may be near 1.
%     efficiency      - (1 - exp(-absorptionCoefficient*rhabdomLength)) *
%                       transduction, about 0.42.
%     receptorDensity - 19767 receptors per mm^2 (mean of 12 places on one
%                       retina, 14400-24800, no trend). Muntz & Raj 1984,
%                       Table 1.
%     receptorDiameter - 2/sqrt(pi*receptorDensity), about 8.0e-6 m: the
%                       circle with each receptor's share of the retina.
%                       Neighboring receptors' microvilli interdigitate
%                       (Muntz & Wentworth 1987, Biol Bull 173:387), so a
%                       receptor collects from all of its share.
%     integrationTime - 0.05 s. Provisional: no Nautilus measurement found.
%     bandwidth       - Effective width of the pigment's absorbance, about
%                       99 nm, to turn lit (per nm) into photons:
%                       pinhole.pigmentBandwidth(wavelength).
%     surfaceLit      - Blue radiance just below the sea surface by day,
%                       17.5 lit. Provisional (sunlit scenes are about 18
%                       lit; Nilsson & Smolka 2021, J R Soc Interface).
%     attenuation     - Kd for blue light in clear ocean water, 0.025 per m.
%                       Provisional: no Coral Sea value; the clearest open
%                       ocean has 0.02-0.03 at 490 nm and pure seawater
%                       about 0.016 (Morel et al. 2007, Biogeosci Discuss
%                       4:2147, Fig. 1).
%     daytimeDepths   - Daytime depth ranges (m), one per row: [160 225]
%                       resting and [489 700] foraging. Dunstan et al.
%                       2011, PLoS ONE 6:e16311 (Osprey Reef).
%     measuredAcuity  - Minimum separable angle (one stripe), [5.5 11.25]
%                       degrees, optomotor drum. Muntz & Raj 1984.
%     drumLuminance   - Luminance of the drum's white stripes, 17 cd/m^2.
%     drumLamp        - "Fluorescent2": CIE F2, the spectrum of the cool
%                       white fluorescent tubes that lit the drum (Muntz &
%                       Raj 1984, p. 255), from ISETCam's data/lights.
%     provisional     - Names of the provisional fields
%
%   See also pinhole.photonLimit, pinhole.depthRadiance, pinhole.lampLit,
%   pinhole.pigmentBandwidth, s_nautilus.

p.imageDistance         = 8.7e-3;
p.pupilRange            = [0.4e-3 2.8e-3];
p.typicalPupil          = 1e-3;
p.mediumIndex           = 1.34;
p.wavelength            = 465;
p.rhabdomLength         = 360e-6;
p.absorptionCoefficient = 0.005e6;
p.transduction          = 0.5;
p.efficiency            = (1 - exp(-p.absorptionCoefficient * p.rhabdomLength)) * p.transduction;
p.receptorDensity       = 19767e6;            % per m^2
p.receptorDiameter      = 2 / sqrt(pi * p.receptorDensity);
p.integrationTime       = 0.05;
p.bandwidth             = pinhole.pigmentBandwidth(p.wavelength);
p.surfaceLit            = 17.5;
p.attenuation           = 0.025;
p.daytimeDepths         = [160 225; 489 700];
p.measuredAcuity        = [5.5 11.25];
p.drumLuminance         = 17;
p.drumLamp              = "Fluorescent2";
p.provisional = ["transduction" "integrationTime" "surfaceLit" "attenuation"];
end
