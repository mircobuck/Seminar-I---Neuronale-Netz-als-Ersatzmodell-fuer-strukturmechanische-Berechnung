function rows = measureModalFemReference10(out)
% Time ten fresh serial FEM solves paired with the latest modal validation run.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
source = fullfile(root,'experiments','modal_mlp64_12bis384_val64_20261206','validation_reference');
val = surrogate.loadDataset(fullfile(source,'val.mat'));
baseVal = surrogate.loadDataset(fullfile(root,'data_generation','data','modal','val.mat'));
added = find(~ismember(val.caseIds,baseVal.caseIds)); assert(numel(added)==52);
cfg = jsondecode(fileread(fullfile(root,'data_generation','configs','data_generation_v1.json')));
fem = struct('meshDivisor',cfg.modal.meshDivisor,'geometricOrder',"quadratic");
% One case at each decile midpoint of a geometry-only estimate of mesh size.
dims = val.inputParameters(added,1:3);
hmax = min(dims(:,2:3),[],2)/fem.meshDivisor;
[~,order] = sort(prod(dims,2)./hmax.^3);
positions = round(0.5+((1:10)'-0.5)*numel(added)/10);
selected = sort(added(order(positions)));
assert(~isfolder(out),'Choose a fresh output directory for each timing run.');
mkdir(out); mkdir(fullfile(out,'cases'));
rows = array2table(val.inputParameters(selected,:),'VariableNames',cellstr(val.parameterNames));
rows = addvars(rows,val.caseIds(selected),'Before',1,'NewVariableNames','CaseId');
writetable(rows,fullfile(out,'design.csv'));
for name = ["Nodes","UpperHz","ModesReturned","ModelSec","MeshSec","SolutionSec","FemSec", ...
        "SaveAndHashSec","ThroughSaveSec","PreviousFemSec","MaxRelativeFrequencyDifference"]
    rows.(name) = nan(height(rows),1);
end
prep = solve_modal_case(baseVal.inputParameters(1,:),fem);
fprintf('Warm-up outside sample: case %d, %.3f s; MATLAB %s\n',baseVal.caseIds(1),prep.seconds,version);
for k=1:height(rows)
    j = selected(k); id = rows.CaseId(k); x = val.inputParameters(j,:);
    destination = fullfile(out,'cases',sprintf('case_%d.mat',id));
    timer = tic;
    [solved,parts] = solve_modal_case(x,fem);
    solverWall = toc(timer);
    modalstudy.artifact(destination,solved);
    endToEnd = toc(timer);
    delta = max(abs(solved.frequencyHz-val.frequencyHz(j,:))./val.frequencyHz(j,:));
    assert(delta<=1e-5,'Six eigenfrequencies do not match reference for case %d.',id);
    rows.Nodes(k) = solved.nodes;
    rows.UpperHz(k) = solved.upperHz; rows.ModesReturned(k) = solved.modeCountReturned;
    rows.ModelSec(k) = parts.modelSeconds; rows.MeshSec(k) = parts.meshSeconds;
    rows.SolutionSec(k) = parts.solutionSeconds; rows.FemSec(k) = solved.seconds;
    rows.SaveAndHashSec(k) = endToEnd-solverWall; rows.ThroughSaveSec(k) = endToEnd;
    rows.PreviousFemSec(k) = val.computationTimeSeconds(j);
    rows.MaxRelativeFrequencyDifference(k) = delta;
    writetable(rows(1:k,:),fullfile(out,'measurements.csv'));
    fprintf('%d/10: %d, model %.3f, mesh %.3f, solve %.3f, FEM %.3f, with save %.3f s\n', ...
        k,id,parts.modelSeconds,parts.meshSeconds,parts.solutionSeconds,solved.seconds,endToEnd);
end
end
