function p = nautilus()
%NAUTILUS The eye of Nautilus pompilius: values from the literature, in SI.
%
%   p = pinhole.nautilus()
%
%   The one place these values live.  The analysis script s_nautilus and
%   pinhole.api.init (the app's defaults) both read them.  Every value has
%   a line in p.basis saying where it came from, starting with one of
%     "measured:"   measured in Nautilus (or a physical constant),
%     "calculated:" computed from other values here,
%     "estimate:"   no Nautilus measurement; a best guess, with how it was
%                   made.
%   p.estimated lists the estimates.  Most of them only scale the photon
%   count, so an error in one moves the results along the light axis
%   without changing their shape (see pinhole.photonLimit).
%
%   Output struct p (SI units)
%     imageDistance   - Pupil to retina (m)
%     pupilRange      - Pupil diameter range [min max] (m)
%     typicalPupil    - A typical pupil diameter (m)
%     mediumIndex     - Refractive index of the fluid in the eye
%     wavelength      - Peak of the visual pigment (nm)
%     rhabdomLength   - Receptor length (m)
%     absorptionCoefficient - Of the rhabdom (1/m)
%     transduction    - Fraction of absorbed photons that give a response
%     efficiency      - Fraction of photons reaching a receptor that it uses
%     receptorDensity - Receptors per m^2
%     receptorDiameter - Receptor diameter d (m)
%     integrationTime - Integration time (s)
%     bandwidth       - Effective width of the pigment's absorbance (nm)
%     surfaceLit      - Daylight radiance just below the sea surface (lit)
%     attenuation     - Diffuse attenuation Kd of blue light (1/m)
%     daytimeDepths   - Daytime depth ranges (m), one [top bottom] per row
%     measuredAcuity  - Minimum separable angle, one stripe (deg)
%     drumLuminance   - Luminance of the acuity drum's white stripes (cd/m^2)
%     drumLamp        - ISETCam lamp spectrum for the drum's light
%     basis           - Struct: one line per field above, the source and,
%                       for estimates, how they were made
%     estimated       - Names of the fields whose basis is an estimate
%
%   See also pinhole.photonLimit, pinhole.depthRadiance, pinhole.lampLit,
%   pinhole.pigmentBandwidth, s_nautilus.

p.imageDistance = 8.7e-3;
b.imageDistance = "measured: 8.7 mm, mean of four eyes, range 8.0-9.1 mm (Muntz & Raj 1984, J Exp Biol 109:253, p. 256)";

p.pupilRange = [0.4e-3 2.8e-3];
b.pupilRange = "measured: 0.4-2.8 mm with light level (Land, Britannica, ""Photoreception""); the pupil is a 2:1 oval (Muntz & Raj 1984 model pupils 1x0.4 to 2.8x1.7 mm)";

p.typicalPupil = 1e-3;
b.typicalPupil = "measured: about 1 mm is ""fairly typical"" (Muntz & Raj 1984, p. 260, citing Hurley, Lange & Hartline 1978)";

p.mediumIndex = 1.34;
b.mediumIndex = "measured: refractive index of seawater in the blue; seawater fills the open eye";

p.wavelength = 465;
b.wavelength = "measured: peak of its one visual pigment, rhodopsin (Hara et al. 1995, Zool Sci 12:195)";

p.rhabdomLength = 360e-6;
b.rhabdomLength = "measured: 345-375 um means on three retinas (Muntz & Raj 1984, p. 256 and Table 1)";

p.absorptionCoefficient = 0.005e6;
b.absorptionCoefficient = "estimate: 0.005 per um, the value for invertebrate rhabdoms in general (Warrant & Nilsson 1998, Vision Res 38:195, as cited); not measured in Nautilus";

p.transduction = 0.5;
b.transduction = "estimate: 0.5, the value usually assumed for invertebrates (Warrant 1999, as cited); locust measures about 0.6, and in dim light it may be near 1";

p.efficiency = (1 - exp(-p.absorptionCoefficient * p.rhabdomLength)) * p.transduction;
b.efficiency = "calculated: (1 - exp(-absorptionCoefficient x rhabdomLength)) x transduction; rests on two estimates";

p.receptorDensity = 19767e6;
b.receptorDensity = "measured: 19767 per mm^2, mean of 12 places on one retina, 14400-24800, no trend (Muntz & Raj 1984, Table 1)";

p.receptorDiameter = 2 / sqrt(pi * p.receptorDensity);
b.receptorDiameter = "calculated: 2/sqrt(pi x receptorDensity), the circle of each receptor's share of the retina; neighbors' microvilli interdigitate, so a receptor collects from all of it (Muntz & Wentworth 1987, Biol Bull 173:387)";

p.integrationTime = 0.05;
b.integrationTime = "estimate: 1/(flicker fusion) for octopus in dim light, 1/(20 Hz) = 50 ms (Hamasaki 1968, as cited in Frontiers in Physiology 2019, 10:1637); a slow, cold-water Nautilus may integrate longer";

p.bandwidth = pinhole.pigmentBandwidth(p.wavelength);
b.bandwidth = "calculated: integral of the Govardovskii et al. 2000 pigment template at 465 nm (pinhole.pigmentBandwidth)";

p.surfaceLit = 17.5;
b.surfaceLit = "estimate: sunlit scenes on land are about 18 lit (Nilsson & Smolka 2021, J R Soc Interface); half a log unit off for losses at the sea surface and a sideways line of sight; not measured under water";

p.attenuation = 0.025;
b.attenuation = "estimate: the middle of clear open ocean, 0.017 (pure seawater) to 0.033 /m (""tenfold every 70 m""); measured 0.02-0.03 /m at 490 nm in the clearest ocean (Morel et al. 2007, Biogeosci Discuss 4:2147, Fig. 1); no Coral Sea value";

p.daytimeDepths = [160 225; 489 700];
b.daytimeDepths = "measured: resting 160-225 m and foraging 489-700 m by day, tagged animals at Osprey Reef (Dunstan et al. 2011, PLoS ONE 6:e16311)";

p.measuredAcuity = [5.5 11.25];
b.measuredAcuity = "measured: optomotor drum, stripes of 11.25 deg followed and 5.5 deg not (Muntz & Raj 1984, p. 259)";

p.drumLuminance = 17;
b.drumLuminance = "measured: white stripes of 17 cd/m^2 (Muntz & Raj 1984, p. 255)";

p.drumLamp = "Fluorescent2";
b.drumLamp = "estimate: CIE F2, the standard cool white fluorescent spectrum (ISETCam data/lights), for the Sylvania F40 cool white tubes that lit the drum (Muntz & Raj 1984, p. 255); their own spectrum was not measured";

p.basis = b;
names = string(fieldnames(b)).';
p.estimated = names(startsWith(string(struct2cell(b)).', "estimate:"));
end
