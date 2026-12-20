function runModalRbfGrid(out)
% Train the one-hidden-layer RBF grid and freeze the validation selection.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
if nargin==0, out=fullfile(root,'experiments','modal_rbf_grid_kmeans'); end
prior=fullfile(root,'experiments','modal_mlp128_val64_20261206');
train=surrogate.loadDataset(fullfile(root,'data_generation','data','modal','train.mat'));
val=surrogate.loadDataset(fullfile(root,'experiments','modal_mlp64_12bis384_val64_20261206','validation_reference','val.mat'));
surrogate.validateTrainingSplits(train,val);
assert(numel(train.caseIds)==384 && numel(val.caseIds)==64);
sizes=[12 24 48 96 192 384]; seeds=[42 43 44]; widths=[0.5 1 2];
if ~isfolder(out), mkdir(out); end
envFile=fullfile(out,'environment.mat');
if ~isfile(envFile)
    metadata=struct('startedPosix',posixtime(datetime('now','TimeZone','UTC')), ...
        'budgetSeconds',Inf,'pilotSpentSeconds',0,'matlab',version,'trainingSizes',sizes, ...
        'networkSeeds',seeds,'widths',widths,'requestedCenters',[8 16 32 64 128],'centerSelection',"kmeans");
    save(envFile,'metadata');
else
    saved=load(envFile,'metadata');
    assert(isfield(saved.metadata,'centerSelection') && saved.metadata.centerSelection=="kmeans", ...
        'study:CheckpointChanged','This study used different RBF centers. Choose a new output folder.');
end
rows=cell(216,1); count=0;
for n=sizes
    oldDir=fullfile(prior,'fits',sprintf('n%03d_d1_seed42',n));
    oldFile=fullfile(oldDir,'result.mat');
    assert(strcmp(surrogate.study.hash(oldFile),strtrim(fileread(fullfile(oldDir,'result.sha256')))));
    old=load(oldFile,'result');
    trainN=modalstudy.subset(train,old.result.trainingIds);
    assert(numel(trainN.caseIds)==n && isequal(trainN.caseIds,old.result.trainingIds) && isequal(val.caseIds,old.result.validationIds));
    for k=unique(min([8 16 32 64 128],n))
        for sigma=widths
            for seed=seeds
                cfg=old.result.config;
                cfg.hiddenWidth=k; cfg.hiddenLayers=1; cfg.seed=seed; cfg.centerCount=k; cfg.rbfWidth=sigma;
                id=string(sprintf('n%03d_k%03d_s%02d_seed%d',n,k,round(sigma*10),seed));
                result=surrogate.study.fitCheckpoint(fullfile(out,'fits',id),"rbf",trainN,val,cfg);
                assert(result.status=="ok" && result.report.centerCount==k && result.undefinedCount==0,'%s: %s',id,result.message);
                count=count+1;
                rows{count}=table(id,n,k,sigma,seed,result.fitSeconds,100*result.medianError,100*result.p95Error,string(result.modelHash),result.report.centerSelection, ...
                    'VariableNames',{'Id','N','K','Sigma','Seed','FitSec','ValMedianPct','ValP95Pct','ModelSHA256','CenterSelection'});
            end
        end
    end
end
runs=vertcat(rows{:}); assert(count==216 && numel(unique(runs.Id))==216);
groups=groupsummary(runs,{'N','K','Sigma'},'mean',{'ValP95Pct','ValMedianPct'});
assert(height(groups)==72 && all(groups.GroupCount==3));
groups=sortrows(groups,{'mean_ValP95Pct','mean_ValMedianPct','N','K','Sigma'});
groups.SelectedOverall=(1:height(groups))'==1;
[~,first]=unique(groups.N,'stable'); groups.SelectedAtN=ismember((1:height(groups))',first);
writetable(runs,fullfile(out,'validation_runs.csv'));
writetable(groups,fullfile(out,'validation_selection.csv'));
writelines(string(surrogate.study.hash(fullfile(out,'validation_selection.csv'))),fullfile(out,'validation_selection.sha256'));
fprintf('Frozen selection: N=%d, K=%d, sigma=%g.\n',groups.N(1),groups.K(1),groups.Sigma(1));
end
