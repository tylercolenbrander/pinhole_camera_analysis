function [waves, theoryWave] = light(source, waveNM)
%LIGHT Wavelengths to compute, and the wavelength used for theory values.
%
%   [waves, theoryWave] = pinhole.api.light(source, waveNM)
%
%   Inputs
%     source - "mono" for a single wavelength, or a broadband spectrum name
%              accepted by pinhole.broadbandPSF: "EE" (equal energy),
%              "tungsten" or "D65"
%     waveNM - The wavelength (nm) when source is "mono"; ignored otherwise
%
%   Outputs
%     waves      - Wavelengths for the wvf (nm).  Broadband uses 400:25:700,
%                  the same grid as s_pinholeSweep.
%     theoryWave - Wavelength for the closed-form values (nm): waveNM for
%                  "mono", 555 nm (peak of the photopic curve) for broadband,
%                  as in the WORKLOG results table.
%
%   See also pinhole.broadbandPSF, pinhole.sweep.

arguments
    source (1,1) string {mustBeMember(source, ["mono", "EE", "tungsten", "D65"])}
    waveNM (1,1) double {mustBePositive}
end

if source == "mono"
    waves = waveNM;
    theoryWave = waveNM;
else
    waves = 400:25:700;
    theoryWave = 555;
end
end
