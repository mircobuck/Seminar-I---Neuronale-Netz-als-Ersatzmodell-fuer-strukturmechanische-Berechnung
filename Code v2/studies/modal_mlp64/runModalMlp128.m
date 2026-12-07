function runModalMlp128(out,study64)
% Repeat the complete 64-wide modal grid, changing only the hidden width.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
out = char(java.io.File(char(out)).getCanonicalPath());
study64 = char(java.io.File(char(study64)).getCanonicalPath());
[parent,name64] = fileparts(study64);
assert(strcmpi(parent,fileparts(out)) && ~strcmpi(out,study64),'Use separate sibling study folders.');
valStudy = fullfile(study64,strtrim(fileread(fullfile(study64,'depth_study_source.txt'))));
earlyFits = fullfile(valStudy,strtrim(fileread(fullfile(valStudy,'fit_source.txt'))),'fits');
sourceCsv = fullfile(study64,'validation_runs.csv');
assert(strcmp(surrogate.study.hash(sourceCsv),strtrim(fileread(fullfile(study64,'validation_runs.sha256')))));
original = readtable(sourceCsv,TextType="string");
assert(height(original)==108 && numel(unique(original.Id))==108);
train = surrogate.loadDataset(fullfile(root,'data_generation','data','modal','train.mat'));
val = surrogate.loadDataset(fullfile(valStudy,'validation_reference','val.mat'));
surrogate.validateTrainingSplits(train,val);
assert(numel(train.caseIds)==384 && numel(val.caseIds)==64);
if ~isfolder(out), mkdir(out); end
marker = fullfile(out,'width_study_source.txt');
if isfile(marker)
    assert(strcmp(strtrim(fileread(marker)),['../' name64]));
else
    assert(isempty(dir(fullfile(out,'fits'))) && ~isfile(fullfile(out,'environment.mat')));
    writelines("../"+string(name64),marker);
end
if ~isfile(fullfile(out,'environment.mat'))
    metadata = struct('startedPosix',posixtime(datetime('now','TimeZone','UTC')), ...
        'budgetSeconds',Inf,'pilotSpentSeconds',0,'matlab',version,'subsetSeed',20261112, ...
        'networkSeeds',[42 43 44],'trainingSizes',[12 24 48 96 192 384],'hiddenWidth',128);
    save(fullfile(out,'environment.mat'),'metadata');
end
rows = original([],:);
details = cell(height(original),1);
[idx,rank] = ndgrid(1:numel(val.caseIds),1:6);
for k=1:height(original)
    row=original(k,:);
    sourceFits=earlyFits;
    if row.Depth==6, sourceFits=fullfile(study64,'fits'); end
    prior=fullfile(sourceFits,row.Id);
    file=fullfile(prior,'result.mat');
    assert(strcmp(surrogate.study.hash(file),strtrim(fileread(fullfile(prior,'result.sha256')))));
    old=load(file,'result');
    assert(old.result.modelHash==row.ModelSHA256);
    subset=modalstudy.subset(train,old.result.trainingIds);
    cfg=old.result.config;
    assert(cfg.hiddenWidth==64 && cfg.hiddenLayers==row.Depth && cfg.seed==row.Seed && numel(subset.caseIds)==row.N);
    cfg.hiddenWidth=128;
    folder=fullfile(out,'fits',row.Id);
    result=surrogate.study.fitCheckpoint(folder,"mlp",subset,val,cfg);
    assert(result.status=="ok",'%s: %s',row.Id,result.message);
    rows(end+1,:)={row.Id,row.N,row.Depth,row.Seed,result.fitSeconds,100*result.medianError, ...
        100*result.p95Error,sum(subset.computationTimeSeconds),string(result.modelHash)};
    model=surrogate.loadModel(fullfile(folder,'model.mat'));
    prediction=surrogate.predictModel(model,val);
    metric=surrogate.evaluatePrediction(prediction,val,struct);
    details{k}=table(repmat(row.Id,numel(idx),1),val.caseIds(idx(:)),rank(:),val.frequencyHz(:), ...
        prediction.frequencyHz(:),100*metric.relativeFrequencyError(:), ...
        'VariableNames',{'Id','CaseId','Rank','FemHz','MlpHz','ErrorPct'});
end
groups=groupsummary(rows,{'N','Depth'},'mean',{'ValP95Pct','ValMedianPct'});
assert(height(groups)==36 && all(groups.GroupCount==3));
groups=sortrows(groups,{'mean_ValP95Pct','mean_ValMedianPct','N','Depth'});
groups.SelectedOverall=(1:height(groups))'==1;
[~,first]=unique(groups.N,'stable'); groups.SelectedAtN=ismember((1:height(groups))',first);
writetable(vertcat(details{:}),fullfile(out,'validation_frequencies.csv'));
writetable(rows,fullfile(out,'validation_runs.csv'));
writelines(string(surrogate.study.hash(fullfile(out,'validation_runs.csv'))),fullfile(out,'validation_runs.sha256'));
writetable(groups,fullfile(out,'validation_selection.csv'));
evaluateModalMlp64(out);
end
