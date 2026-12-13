function result = runSteppedBeamCurve(phase,workers)
%runSteppedBeamCurve Learning curves on 384 training and 96 holdout beams.
% Run from Code v2. "generate" resumes missing blocks. "evaluate" refits
% all models using existing blocks. "plot" needs only the metrics.
% "checks" refines four holdout meshes after evaluation.
% To generate with a thread pool, use runSteppedBeamCurve("generate",3).
arguments
    phase (1,1) string {mustBeMember(phase,["generate","evaluate","plot","checks","all"])} = "all"
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
end
root = fileparts(mfilename('fullpath'));
previous = path;
restore = onCleanup(@() path(previous));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
out = fullfile(root,'experiments','stepped_beam_learningcurve');
result = out;
if phase=="generate" || phase=="all"
    T = generate(root,out,workers);
elseif phase=="evaluate" || phase=="checks"
    T = stepstudy.curveReferences(root,out,0,true);
end
if phase=="evaluate" || phase=="all" || phase=="checks"
    % Single-thread linear algebra avoids oversubscription on small BFGS fits.
    originalThreads = maxNumCompThreads(1);
    restoreThreads = onCleanup(@() maxNumCompThreads(originalThreads));
end
if phase=="evaluate" || phase=="all"
    result = stepstudy.evaluateCurve(T,out);
end
if phase=="checks"
    result = stepstudy.checkCurveMesh(T,out);
elseif phase=="all"
    stepstudy.checkCurveMesh(T,out);
end
if ismember(phase,["evaluate","plot","all"])
    stepstudy.plotCurve(out)
end
end

function T = generate(root,out,workers)
if workers>0 && isempty(gcp('nocreate'))
    pool = parpool('Threads',workers);
    closePool = onCleanup(@() delete(pool));
end
T = stepstudy.curveReferences(root,out,workers);
end
