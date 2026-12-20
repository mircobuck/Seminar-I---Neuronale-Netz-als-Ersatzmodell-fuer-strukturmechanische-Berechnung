function addModalMlp64Depth6(out,base)
% Extend the 64-case validation study with a sixth hidden layer and its timings.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
out = char(java.io.File(char(out)).getCanonicalPath());
base = char(java.io.File(char(base)).getCanonicalPath());
[parent,baseName] = fileparts(base);
assert(strcmpi(fileparts(out),parent) && ~strcmpi(out,base),'Use separate sibling study folders.');
oldFits = fullfile(base,strtrim(fileread(fullfile(base,'fit_source.txt'))),'fits');
baseCsv = fullfile(base,'validation_runs.csv');
assert(strcmp(surrogate.study.hash(baseCsv),strtrim(fileread(fullfile(base,'validation_runs.sha256')))));
rows = readtable(baseCsv,TextType="string");
assert(height(rows)==90 && isequal(unique(rows.Depth)',1:5));
if ~isfolder(out), mkdir(out); end
val = surrogate.loadDataset(fullfile(base,'validation_reference','val.mat'));
train = surrogate.loadDataset(fullfile(root,'data_generation','data','modal','train.mat'));
surrogate.validateTrainingSplits(train,val);
assert(numel(val.caseIds)==64 && numel(train.caseIds)==384);
sizes = [12 24 48 96 192 384]; seeds = [42 43 44];
if ~isfile(fullfile(out,'environment.mat'))
    metadata = struct('startedPosix',posixtime(datetime('now','TimeZone','UTC')), ...
        'budgetSeconds',Inf,'pilotSpentSeconds',0,'matlab',version,'subsetSeed',20261112, ...
        'networkSeeds',seeds,'trainingSizes',sizes,'newDepth',6);
    save(fullfile(out,'environment.mat'),'metadata');
end
writelines("../"+string(baseName),fullfile(out,'depth_study_source.txt'));
details = cell(numel(sizes)*numel(seeds),1); n=0;
[j,r] = ndgrid(1:numel(val.caseIds),1:6);
for N=sizes
    for seed=seeds
        n=n+1;
        % Adopt the exact training IDs, ordering and settings of the corresponding five-layer run.
        oldId = sprintf('n%03d_d5_seed%d',N,seed);
        checkpoint = fullfile(oldFits,oldId,'result.mat');
        assert(strcmp(surrogate.study.hash(checkpoint),strtrim(fileread(fullfile(oldFits,oldId,'result.sha256')))));
        old = load(checkpoint,'result');
        assert(old.result.modelHash==rows.ModelSHA256(rows.Id==oldId));
        subset = modalstudy.subset(train,old.result.trainingIds);
        cfg = old.result.config;
        assert(cfg.hiddenWidth==64 && cfg.hiddenLayers==5 && cfg.seed==seed && numel(subset.caseIds)==N);
        cfg.hiddenLayers=6;
        id=string(sprintf('n%03d_d6_seed%d',N,seed));
        folder=fullfile(out,'fits',id);
        result=surrogate.study.fitCheckpoint(folder,"mlp",subset,val,cfg);
        assert(result.status=="ok",'%s: %s',id,result.message);
        rows(end+1,:)={id,N,6,seed,result.fitSeconds,100*result.medianError,100*result.p95Error, ...
            sum(subset.computationTimeSeconds),string(result.modelHash)};
        model=surrogate.loadModel(fullfile(folder,'model.mat'));
        prediction=surrogate.predictModel(model,val);
        metric=surrogate.evaluatePrediction(prediction,val,struct);
        details{n}=table(repmat(id,numel(j),1),val.caseIds(j(:)),r(:),val.frequencyHz(:), ...
            prediction.frequencyHz(:),100*metric.relativeFrequencyError(:), ...
            'VariableNames',{'Id','CaseId','Rank','FemHz','MlpHz','ErrorPct'});
    end
end
rows=sortrows(rows,{'N','Depth','Seed'});
assert(height(rows)==108 && numel(unique(rows.Id))==108);
groups=groupsummary(rows,{'N','Depth'},'mean',{'ValP95Pct','ValMedianPct'});
assert(height(groups)==36 && all(groups.GroupCount==3));
groups=sortrows(groups,{'mean_ValP95Pct','mean_ValMedianPct','N','Depth'});
groups.SelectedOverall=(1:height(groups))'==1;
[~,first]=unique(groups.N,'stable'); groups.SelectedAtN=ismember((1:height(groups))',first);
prior=readtable(fullfile(base,'validation_frequencies.csv'),TextType="string");
writetable([prior;vertcat(details{:})],fullfile(out,'validation_frequencies.csv'));
writetable(rows,fullfile(out,'validation_runs.csv'));
writelines(string(surrogate.study.hash(fullfile(out,'validation_runs.csv'))),fullfile(out,'validation_runs.sha256'));
writetable(groups,fullfile(out,'validation_selection.csv'));
evaluateModalMlp64(out);
end
