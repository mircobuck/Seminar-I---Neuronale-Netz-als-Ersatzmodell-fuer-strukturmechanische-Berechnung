function revalidateModalMlp64(out,original)
% Re-score the saved models and transfer their original timing and test measurements.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
out = char(java.io.File(char(out)).getCanonicalPath());
original = char(java.io.File(char(original)).getCanonicalPath());
[parent,originName] = fileparts(original);
assert(strcmpi(parent,fileparts(out)) && ~strcmpi(out,original), ...
    'Use separate sibling directories for the frozen study and the new validation.');
val = surrogate.loadDataset(fullfile(out,'validation_reference','val.mat'));
source = fullfile(root,'data_generation','data','modal');
train = surrogate.loadDataset(fullfile(source,'train.mat'));
oldVal = surrogate.loadDataset(fullfile(source,'val.mat'));
surrogate.validateTrainingSplits(train,val);
assert(numel(val.caseIds)==64 && isequal(val.caseIds(1:12),oldVal.caseIds) && ...
    isequal(val.frequencyHz(1:12,:),oldVal.frequencyHz) && ...
    isequal(val.inputParameters(1:12,:),oldVal.inputParameters));
design = readtable(fullfile(source,'design.csv'),TextType="string");
test = design(design.split=="test",:);
assert(height(test)==64 && isempty(intersect(test.id,val.caseIds)) && ...
    ~any(ismember(test{:,cellstr(val.parameterNames)},val.inputParameters,'rows')));
oldScores = fullfile(original,'validation_runs.csv');
assert(strcmp(surrogate.study.hash(oldScores),strtrim(fileread(fullfile(original,'validation_runs.sha256')))));
rows = readtable(oldScores,TextType="string");
assert(height(rows)==90 && numel(unique(rows.Id))==90);
[caseRow,rank] = ndgrid(1:64,1:6);
observations = cell(height(rows),1);
for k=1:height(rows)
    modelFile = fullfile(original,'fits',rows.Id(k),'model.mat');
    assert(strcmp(surrogate.study.hash(modelFile),rows.ModelSHA256(k)));
    model = surrogate.loadModel(modelFile);
    pred = surrogate.predictModel(model,val);
    metric = surrogate.evaluatePrediction(pred,val,struct);
    e = metric.relativeFrequencyError;
    old = surrogate.study.summarizeErrors(e(1:12,:));
    assert(max(abs(100*[old.median,old.p95]-[rows.ValMedianPct(k),rows.ValP95Pct(k)]))<0.002, ...
        'Original validation scores not reproduced for %s.',rows.Id(k));
    score = surrogate.study.summarizeErrors(e);
    assert(score.definedCount==384);
    rows.ValMedianPct(k) = 100*score.median; rows.ValP95Pct(k) = 100*score.p95;
    observations{k} = table(repmat(rows.Id(k),numel(rank),1),val.caseIds(caseRow(:)),rank(:), ...
        val.frequencyHz(:),pred.frequencyHz(:),100*e(:), ...
        'VariableNames',{'Id','CaseId','Rank','FemHz','MlpHz','ErrorPct'});
end
groups = groupsummary(rows,{'N','Depth'},'mean',{'ValP95Pct','ValMedianPct'});
assert(height(groups)==30 && all(groups.GroupCount==3));
groups = sortrows(groups,{'mean_ValP95Pct','mean_ValMedianPct','N','Depth'});
groups.SelectedOverall = (1:height(groups))'==1;
[~,first] = unique(groups.N,'stable');
groups.SelectedAtN = ismember((1:height(groups))',first);
writetable(vertcat(observations{:}),fullfile(out,'validation_frequencies.csv'));
writetable(rows,fullfile(out,'validation_runs.csv'));
writelines(string(surrogate.study.hash(fullfile(out,'validation_runs.csv'))),fullfile(out,'validation_runs.sha256'));
writetable(groups,fullfile(out,'validation_selection.csv'));

% Only after selection is fixed, attach the already measured independent test and timing columns.
runs = readtable(fullfile(original,'run_results.csv'),TextType="string");
[found,loc] = ismember(runs.Id,rows.Id);
assert(height(runs)==90 && all(found) && isequal(runs.ModelSHA256,rows.ModelSHA256(loc)));
runs.ValMedianPct = rows.ValMedianPct(loc); runs.ValP95Pct = rows.ValP95Pct(loc);
writetable(runs,fullfile(out,'run_results.csv'));
summary = readtable(fullfile(original,'configuration_summary.csv'));
[found,loc] = ismember(summary{:,{'N','Depth'}},groups{:,{'N','Depth'}},'rows');
assert(height(summary)==30 && all(found));
for name=["mean_ValP95Pct","mean_ValMedianPct","SelectedOverall","SelectedAtN"]
    summary.(name) = groups.(name)(loc);
end
writetable(summary,fullfile(out,'configuration_summary.csv'));
for name=["test_frequencies.csv","training_fem_times.csv"]
    copyfile(fullfile(original,name),fullfile(out,name),'f');
end
writelines("../"+string(originName),fullfile(out,'fit_source.txt'));
fprintf('Validation complete for 90 frozen models; selected N=%d, depth=%d.\n',groups.N(1),groups.Depth(1));
end
