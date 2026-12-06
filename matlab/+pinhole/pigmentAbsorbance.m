function s = pigmentAbsorbance(wave, lambdaMax)
%PIGMENTABSORBANCE Normalized absorbance of a visual pigment (alpha band).
%
%   s = pinhole.pigmentAbsorbance(wave, lambdaMax)
%
%   The A1 (retinal) template of Govardovskii et al. 2000, Vis Neurosci
%   17:509, alpha band only:
%
%       s(x) = 1 / (exp(A(a - x)) + exp(B(b - x)) + exp(C(c - x)) + D),
%       x = lambdaMax / lambda,
%
%   A = 69.7, a = 0.8795 + 0.0459 exp(-(lambdaMax - 300)^2 / 11940),
%   B = 28, b = 0.922, C = -14.9, c = 1.104, D = 0.674.  The beta band
%   (near-UV) is left out: daylight at depth has almost no UV.
%
%   Inputs
%     wave      - Wavelengths (nm), any size
%     lambdaMax - Wavelength of peak absorbance (nm)
%
%   Output
%     s - Absorbance relative to its peak (1 at lambdaMax), size of wave
%
%   See also pinhole.pigmentBandwidth, pinhole.lampLit, pinhole.nautilus.

arguments
    wave      double {mustBePositive}
    lambdaMax (1,1) double {mustBeBetween(lambdaMax, 350, 700)}
end
x = lambdaMax ./ wave;
a = 0.8795 + 0.0459 * exp(-(lambdaMax - 300)^2 / 11940);
s = 1 ./ (exp(69.7 * (a - x)) + exp(28 * (0.922 - x)) + exp(-14.9 * (1.104 - x)) + 0.674);
end
