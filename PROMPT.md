This file is the initial prompt that was used to create this repository with Claude Code.

Follow AGENTS.md.

I am developing analysis code in MATLAB using ISETCam to analyze pinhole camera systems. The goal is to have a polished project analysis that can be used to contribute a figure and tutorial to the Foundations of Image Systems Engineering (FISE) textbook.

Use the ISETCam repo (optionally along with ISETFise as well for exmaples) to develop MATLAB code that satisfies the following points:

- follow the instructions in PROJECT DESCRIPTION below; you may create multiple different scripts if needed for different parts of the project
- create a worklog that records all actions taken and decisions made while writing the code
- ignore the stretch goals for now, but create a section in the worklog that has open items, and put them there as open items for future work
- as another stretch goal (don't execute yet, keep as open item), I want to be able to model different pinhole shapes, such as the different shapes from animal eyes
- come up with a plan for the MATLAB code and present it with any follow up questions before proceeding

PROJECT DESCRIPTION:

Pinhole camera: what is the best pinhole size?
Question: What pinhole diameter gives the sharpest image, and how does the answer depend on object distance and wavelength?

Book: 7.2 Pinhole optics and 9.3 Sources of blur. Section 9.3.3 finds the pinhole size at which the geometric blur equals the Airy disk; the script fise_diffraction does this calculation. (link to book: https://wandell.github.io/FISE-git/)

Project: Go from blur sizes to images. Model the pinhole PSF as geometric blur combined with diffraction, using ISETCam's wavefront optics (as in fise_oiAperture). A pinhole has no best-focus plane: fix the pinhole-to-image distance L (it sets the magnification) and vary the object distance. Sweep the pinhole diameter at several object distances and wavelengths, render a test scene, and measure sharpness (PSF width or MTF50). Find the best diameter, and compare it with the crossover in Section 9.3.3 and with Lord Rayleigh's classic rule, d ≈ 1.9√(λL), where L is the distance from the pinhole to the image plane.

Stretch goals: (a) Near the best size the pinhole operates in the Fresnel rather than the Fraunhofer regime (Section 9.4), so the simple model is an approximation; compute the Fresnel PSF directly and see whether the answer changes. (b) Add a sensor and vary its pixel size from 1 micron to 4 microns to see how much the optics impacts the sensor response.

Starting code: fise_diffraction, t_opticsAiryDisk, fise_oiAperture. Contribution to FISE: a figure and tutorial for Section 9.3.3.

