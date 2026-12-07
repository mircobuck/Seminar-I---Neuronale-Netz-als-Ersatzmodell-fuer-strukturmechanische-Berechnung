function runModalMlp64(out,fitSource)
% Train the legacy grid, or reuse its frozen fits for the 64-case validation.
% runModalMlp64(newOutput,originalStudy) adds 52 FEM references and re-scores the models.
extensionFile = fullfile(out,'depth_study_source.txt');
if nargin==1 && isfile(extensionFile)
    addModalMlp64Depth6(out,fullfile(out,strtrim(fileread(extensionFile))));
    return
end
sourceFile = fullfile(out,'fit_source.txt');
if nargin<2 && isfile(sourceFile)
    fitSource = fullfile(out,strtrim(fileread(sourceFile)));
end
if exist('fitSource','var')
    assert(isfile(fullfile(fitSource,'validation_runs.csv')),'Missing original model study.');
    assert(~strcmpi(char(java.io.File(char(out)).getCanonicalPath()), ...
        char(java.io.File(char(fitSource)).getCanonicalPath())),'Use a separate output directory.');
    extendModalValidation64(out);
    revalidateModalMlp64(out,fitSource);
    return
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
dataDir = fullfile(root,'data_generation','data','modal');
train = surrogate.loadDataset(fullfile(dataDir,'train.mat'));
val = surrogate.loadDataset(fullfile(dataDir,'val.mat'));
surrogate.validateTrainingSplits(train,val);
assert(numel(train.caseIds)==384 && numel(val.caseIds)==12);
assert(all(isfinite(train.computationTimeSeconds) & train.computationTimeSeconds>0));
sizes = [12 24 48 96 192 384];
seeds = [42 43 44];
opts = struct('training_sizes',sizes,'seeds_selection',20261112);
sets = modalstudy.subsets(train,opts);
if ~isfolder(out), mkdir(out); end
envFile = fullfile(out,'environment.mat');
if ~isfile(envFile)
    metadata = struct('startedPosix',posixtime(datetime('now','TimeZone','UTC')), ...
        'budgetSeconds',Inf,'pilotSpentSeconds',0,'matlab',version, ...
        'subsetSeed',opts.seeds_selection,'networkSeeds',seeds,'trainingSizes',sizes);
    save(envFile,'metadata');
end
rows = table;
for k = 1:numel(sizes)
    subset = modalstudy.subset(train,sets{k});
    for depth = 1:5
        for seed = seeds
            config = struct('hiddenWidth',64,'hiddenLayers',depth,'seed',seed, ...
                'maxEpochs',200,'optimizer',"adam",'miniBatchSize',min(32,sizes(k)), ...
                'learningRate',0.001,'lossMode',"standardized_output_mse");
            id = string(sprintf('n%03d_d%d_seed%d',sizes(k),depth,seed));
            result = surrogate.study.fitCheckpoint(fullfile(out,'fits',id),"mlp",subset,val,config);
            assert(result.status=="ok",'%s: %s',id,result.message);
            row = table(id,sizes(k),depth,seed,result.fitSeconds, ...
                result.medianError*100,result.p95Error*100,sum(subset.computationTimeSeconds), ...
                string(result.modelHash),'VariableNames',{'Id','N','Depth','Seed','FitSec', ...
                'ValMedianPct','ValP95Pct','HistoricalTrainFemSec','ModelSHA256'});
            rows = [rows;row]; %#ok<AGROW>
        end
    end
end
assert(height(rows)==90 && numel(unique(rows.Id))==90);
writetable(rows,fullfile(out,'validation_runs.csv'));
groups = groupsummary(rows,{'N','Depth'},'mean',{'ValP95Pct','ValMedianPct'});
assert(height(groups)==30 && all(groups.GroupCount==3));
groups = sortrows(groups,{'mean_ValP95Pct','mean_ValMedianPct','N','Depth'});
groups.SelectedOverall = (1:height(groups))'==1;
[~,first] = unique(groups.N,'stable');
groups.SelectedAtN = ismember((1:height(groups))',first);
writetable(groups,fullfile(out,'validation_selection.csv'));
writelines(string(surrogate.study.hash(fullfile(out,'validation_runs.csv'))), ...
    fullfile(out,'validation_runs.sha256'));
fprintf('Training and validation complete: %d models.\n',height(rows));
end
