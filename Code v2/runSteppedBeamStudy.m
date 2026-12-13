function result = runSteppedBeamStudy(phase)
%runSteppedBeamStudy Reproduce the 24-beam study from Code v2.
% "all" regenerates 3D data, numerical checks, predictions, and plots.
% "evaluate" reuses references.csv for the leave-one-beam-out fits.
% "checks" repeats only the numerical reference checks.
% "paired" computes the separate control without a step, never used to fit.
% "plot" reads only the stored tables. Outputs go to experiments/stepped_beam_24.
arguments
    phase (1,1) string {mustBeMember(phase,["all","generate","evaluate","checks","paired","plot"])} = "all"
end
root = fileparts(mfilename('fullpath'));
previous = path;
restore = onCleanup(@() path(previous));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
out = fullfile(root,'experiments','stepped_beam_24');
result = out;
if phase=="generate" || phase=="all"
    stepstudy.references(out);
end
if phase=="generate", return, end
% Round-trip every run through the same file, including the first one.
T = readtable(fullfile(out,'references.csv'));
if phase=="checks" || phase=="all"
    result = stepstudy.checkReferences(T,root,out);
end
if phase=="paired" || phase=="all"
    result = stepstudy.pairedControl(T,out);
end
if phase=="evaluate" || phase=="all"
    result = stepstudy.evaluate(T,out);
end
if any(phase==["all","evaluate","plot"])
    stepstudy.plotResults(T,out);
end
end
