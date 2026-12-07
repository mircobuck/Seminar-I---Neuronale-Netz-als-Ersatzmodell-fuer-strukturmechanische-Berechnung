function evaluateModalMlp64(out)
% Evaluate the fixed grid and time the seed-42 model of each configuration.
sourceFile = fullfile(out,'fit_source.txt');
if isfile(sourceFile)
    revalidateModalMlp64(out,fullfile(out,strtrim(fileread(sourceFile))));
    return
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
valFile = fullfile(out,'validation_runs.csv');
assert(strcmp(surrogate.study.hash(valFile),strtrim(fileread(fullfile(out,'validation_runs.sha256')))));
rows = readtable(valFile,TextType="string");
selection = readtable(fullfile(out,'validation_selection.csv'));
dataDir = fullfile(root,'data_generation','data','modal');
extensionFile = fullfile(out,'depth_study_source.txt');
expanded = isfile(extensionFile);
widthFile = fullfile(out,'width_study_source.txt');
if isfile(widthFile)
    study64 = fullfile(out,strtrim(fileread(widthFile)));
    valStudy = fullfile(study64,strtrim(fileread(fullfile(study64,'depth_study_source.txt'))));
    expectedGroups = 36;
    validationPath = fullfile(valStudy,'validation_reference','val.mat');
elseif expanded
    base = fullfile(out,strtrim(fileread(extensionFile)));
    expectedGroups = 36;
    validationPath = fullfile(base,'validation_reference','val.mat');
else
    expectedGroups = 30;
    validationPath = fullfile(dataDir,'val.mat');
end
assert(height(rows)==3*expectedGroups && height(selection)==expectedGroups && sum(selection.SelectedOverall)==1);
if expanded
    rows = rows(rows.Depth==6,:);
    assert(height(rows)==18);
end
test = surrogate.loadDataset(fullfile(dataDir,'test.mat'));
train = surrogate.loadDataset(fullfile(dataDir,'train.mat'));
val = surrogate.loadDataset(validationPath);
assert(numel(test.caseIds)==64 && isempty(intersect(test.caseIds,[train.caseIds;val.caseIds])));
assert(~any(ismember(test.inputParameters,[train.inputParameters;val.inputParameters],'rows')));
femFile = fullfile(root,'experiments','comparison_dual_20261124','modal','benchmark','fem_raw.csv');
raw = readtable(femFile);
fem = groupsummary(raw,'CaseId','median','Seconds');
assert(height(fem)==12 && all(fem.GroupCount==2));
bench = modalstudy.subset(test,fem.CaseId);
femSingle = median(fem.median_Seconds);
femBatch = sum(fem.median_Seconds);
names = {'TestMedianPct','TestP95Pct','OrderViolations','LoadSec'};
for j = 1:numel(names)
    rows.(names{j}) = nan(height(rows),1);
end
timing = table;
observations = cell(height(rows),1);
for k = 1:height(rows)
    row = rows(k,:);
    file = fullfile(out,'fits',row.Id,'model.mat');
    assert(strcmp(surrogate.study.hash(file),row.ModelSHA256),'Model fingerprint mismatch.');
    before = tic;
    model = surrogate.loadModel(file);
    rows.LoadSec(k) = toc(before);
    prediction = surrogate.predictModel(model,test);
    metric = surrogate.evaluatePrediction(prediction,test,struct);
    s = surrogate.study.summarizeErrors(metric.relativeFrequencyError);
    assert(s.definedCount==384);
    rows.TestMedianPct(k) = 100*s.median;
    rows.TestP95Pct(k) = 100*s.p95;
    rows.OrderViolations(k) = sum(metric.orderViolation);
    [idx,rank] = ndgrid(1:numel(test.caseIds),1:6);
    observations{k} = table(repmat(row.Id,numel(idx),1),test.caseIds(idx(:)),rank(:), ...
        test.frequencyHz(:),prediction.frequencyHz(:),100*metric.relativeFrequencyError(:), ...
        'VariableNames',{'Id','CaseId','Rank','FemHz','MlpHz','ErrorPct'});
    if row.Seed==42
        benchFile = fullfile(out,'fits',row.Id,'prediction_benchmark.mat');
        if isfile(benchFile)
            b = load(benchFile);
            assert(b.modelHash==row.ModelSHA256 && isequal(b.caseIds,bench.caseIds));
        else
            b = modalstudy.timeNetwork(model,bench);
            b.modelHash = row.ModelSHA256;
            b.caseIds = bench.caseIds;
            tempFile = string(tempname(out))+".mat";
            save(tempFile,'-struct','b'); movefile(tempFile,benchFile);
        end
        single = median(median(b.singleSeconds,2));
        batch = median(b.batchSeconds);
        fit = row.FitSec; dataCost = row.HistoricalTrainFemSec;
        % Data estimates use the arithmetic mean for cumulative solver time.
        approx = row.N * mean(fem.median_Seconds);
        saving = femSingle-single;
        assert(saving>0 && femBatch>batch);
        meanSingle = mean(median(b.singleSeconds,2));
        pairedSaving = mean(fem.median_Seconds) - meanSingle;
        assert(pairedSaving>0);
        t = table(row.N,row.Depth,fit,rows.LoadSec(k),single,batch,femSingle,femBatch,dataCost,approx, ...
            ceil(fit/saving),ceil((dataCost+fit)/saving),ceil((approx+fit)/saving), ...
            12*ceil((approx+fit)/(femBatch-batch)), ...
            'VariableNames',{'N','Depth','FitSecSeed42','LoadSecSeed42','MlpSingleSec','MlpBatch12Sec', ...
            'FemSingleSec','FemBatch12Sec','HistoricalTrainFemSec','EstimatedTrainFemSec', ...
            'BreakEvenFit','BreakEvenHistoricalDataFit','BreakEvenEstimatedDataFit','BreakEvenEstimatedBatchCases'});
        t.FemMeanSingleSec = mean(fem.median_Seconds);
        t.MlpMeanSingleSec = meanSingle;
        t.BreakEvenPairedFitLoad = ceil((fit+t.LoadSecSeed42)/pairedSaving);
        t.BreakEvenPairedDataFitLoad = ceil((approx+fit+t.LoadSecSeed42)/pairedSaving);
        t.BreakEvenPairedHistoricalDataFitLoad = ceil((dataCost+fit+t.LoadSecSeed42)/pairedSaving);
        timing = [timing;t]; %#ok<AGROW>
    end
end
allCases = vertcat(observations{:});
if expanded
    prior = readtable(fullfile(base,'run_results.csv'),TextType="string");
    rows = sortrows([prior;rows],{'N','Depth','Seed'});
    priorCases = readtable(fullfile(base,'test_frequencies.csv'),TextType="string");
    allCases = [priorCases;allCases];
    priorSummary = readtable(fullfile(base,'configuration_summary.csv'));
    timing = [priorSummary(:,timing.Properties.VariableNames);timing];
end
assert(height(allCases)==height(rows)*384 && height(timing)==expectedGroups);
writetable(allCases,fullfile(out,'test_frequencies.csv'));
writetable(rows,fullfile(out,'run_results.csv'));
summary = groupsummary(rows,{'N','Depth'},'mean',{'ValMedianPct','ValP95Pct','TestMedianPct','TestP95Pct'});
spread = groupsummary(rows,{'N','Depth'},{'min','max'},'TestP95Pct');
fitTimes = groupsummary(rows,{'N','Depth'},'median','FitSec');
summary = innerjoin(summary,spread(:,{'N','Depth','min_TestP95Pct','max_TestP95Pct'}),'Keys',{'N','Depth'});
summary = innerjoin(summary,fitTimes(:,{'N','Depth','median_FitSec'}),'Keys',{'N','Depth'});
summary = innerjoin(summary,timing,'Keys',{'N','Depth'});
summary = innerjoin(summary,selection(:,{'N','Depth','SelectedAtN','SelectedOverall'}),'Keys',{'N','Depth'});
assert(height(summary)==expectedGroups && all(summary.GroupCount==3));
writetable(sortrows(summary,{'N','Depth'}),fullfile(out,'configuration_summary.csv'));
writetable(table(train.caseIds,train.computationTimeSeconds(:), ...
    'VariableNames',{'CaseId','HistoricalFemSec'}),fullfile(out,'training_fem_times.csv'));
fprintf('Evaluation complete: %d networks, %d test frequency predictions.\n',height(rows),height(allCases));
end
