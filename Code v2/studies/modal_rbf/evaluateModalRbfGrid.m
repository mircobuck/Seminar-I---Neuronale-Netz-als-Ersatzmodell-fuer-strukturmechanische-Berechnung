function evaluateModalRbfGrid(out)
% Evaluate the frozen grid and measure seed 42 using the MLP timing protocol.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
if nargin==0, out=fullfile(root,'experiments','modal_rbf_grid_20261206'); end
prior=fullfile(root,'experiments','modal_mlp128_val64_20261206');
selectionFile=fullfile(out,'validation_selection.csv');
assert(strcmp(surrogate.study.hash(selectionFile),strtrim(fileread(fullfile(out,'validation_selection.sha256')))));
groups=readtable(selectionFile);
runs=readtable(fullfile(out,'validation_runs.csv'),TextType="string");
assert(height(runs)==216 && height(groups)==72 && sum(groups.SelectedAtN)==6 && sum(groups.SelectedOverall)==1);
data=fullfile(root,'data_generation','data','modal');
train=surrogate.loadDataset(fullfile(data,'train.mat'));
test=surrogate.loadDataset(fullfile(data,'test.mat'));
val=surrogate.loadDataset(fullfile(root,'experiments','modal_mlp64_12bis384_val64_20261206','validation_reference','val.mat'));
assert(numel(test.caseIds)==64 && isempty(intersect(test.caseIds,[train.caseIds;val.caseIds])) && ...
    ~any(ismember(test.inputParameters,[train.inputParameters;val.inputParameters],'rows')));
femFile=fullfile(root,'experiments','comparison_dual_20261124','modal','benchmark','fem_raw.csv');
fem=groupsummary(readtable(femFile),'CaseId','median','Seconds');
assert(height(fem)==12 && all(fem.GroupCount==2));
bench=modalstudy.subset(test,fem.CaseId);
times=readtable(fullfile(prior,'fem_zeitkorrektur.csv'));
assert(numel(unique(times.CaseId))==384 && all(times.AwakeFemSec>0) && all(isfinite(val.computationTimeSeconds)));
valCost=sum(val.computationTimeSeconds);
femSec=mean(fem.median_Seconds);
[caseNo,rank]=ndgrid(1:64,1:6);
observations=cell(height(runs),1);
benchRows=cell(height(groups),1);
j=0;
for i=1:height(runs)
    row=runs(i,:); folder=fullfile(out,'fits',row.Id);
    file=fullfile(folder,'model.mat');
    assert(strcmp(surrogate.study.hash(file),row.ModelSHA256));
    timer=tic; model=surrogate.loadModel(file); loadSec=toc(timer);
    pred=surrogate.predictModel(model,test);
    metric=surrogate.evaluatePrediction(pred,test,struct);
    stat=surrogate.study.summarizeErrors(metric.relativeFrequencyError);
    assert(stat.definedCount==384);
    runs.TestMedianPct(i)=100*stat.median; runs.TestP95Pct(i)=100*stat.p95;
    runs.OrderViolations(i)=sum(metric.orderViolation);
    observations{i}=table(repmat(row.Id,numel(rank),1),test.caseIds(caseNo(:)),rank(:), ...
        test.frequencyHz(:),pred.frequencyHz(:),100*metric.relativeFrequencyError(:), ...
        'VariableNames',{'Id','CaseId','Rank','FemHz','RbfHz','ErrorPct'});
    if row.Seed~=42, continue; end
    j=j+1;
    bfile=fullfile(folder,'prediction_benchmark.mat');
    if isfile(bfile)
        b=load(bfile);
        assert(b.modelHash==row.ModelSHA256 && isequal(b.caseIds,bench.caseIds));
    else
        b=modalstudy.timeNetwork(model,bench);
        b.modelHash=row.ModelSHA256; b.caseIds=bench.caseIds; b.loadSec=loadSec;
        staging=string(tempname(folder))+".mat"; save(staging,'-struct','b'); movefile(staging,bfile);
    end
    assert(isequal(size(b.singleSeconds),[12 30]) && numel(b.batchSeconds)==30 && all(b.singleSeconds>0,'all'));
    rbfSec=mean(median(b.singleSeconds,2));
    fitted=load(fullfile(folder,'result.mat'),'result');
    [found,loc]=ismember(fitted.result.trainingIds,times.CaseId);
    assert(all(found) && numel(loc)==row.N);
    trainCost=sum(times.AwakeFemSec(loc)); saving=femSec-rbfSec; assert(saving>0);
    fixedCost=trainCost+row.FitSec+b.loadSec;
    benchRows{j}=table(row.N,row.K,row.Sigma,row.FitSec,b.loadSec,rbfSec,median(b.batchSeconds),femSec, ...
        sum(fem.median_Seconds),trainCost,valCost,ceil((row.FitSec+b.loadSec)/saving),ceil(fixedCost/saving), ...
        'VariableNames',{'N','K','Sigma','FitSecSeed42','LoadSec','RbfSingleSec','RbfBatch12Sec','FemSingleSec', ...
        'FemSeq12Sec','TrainFemSec','ValidationFemSec','BreakEvenExisting','BreakEvenFixed'});
    fprintf('Timed %d/72: %s\n',j,row.Id);
end
keys={'N','K','Sigma'};
testStats=groupsummary(runs,keys,'mean',{'TestMedianPct','TestP95Pct'});
spread=groupsummary(runs,keys,{'min','max'},'TestP95Pct');
groups=innerjoin(groups,testStats(:,[keys {'mean_TestMedianPct','mean_TestP95Pct'}]),'Keys',keys);
groups=innerjoin(groups,spread(:,[keys {'min_TestP95Pct','max_TestP95Pct'}]),'Keys',keys);
groups=innerjoin(groups,vertcat(benchRows{:}),'Keys',keys);
assert(height(groups)==72 && j==72);
winners=sortrows(groups(logical(groups.SelectedAtN),:),'N');
for i=1:height(winners)
    chosen=runs.N==winners.N(i);
    winners.SearchFits(i)=sum(chosen); winners.SearchFitSec(i)=sum(runs.FitSec(chosen));
    winners.BreakEvenSearchAtN(i)=ceil((winners.TrainFemSec(i)+valCost+winners.SearchFitSec(i)+winners.LoadSec(i)) / ...
        (femSec-winners.RbfSingleSec(i)));
end
win=groups(logical(groups.SelectedOverall),:);
search=win(:,[keys {'RbfSingleSec','FemSingleSec','LoadSec'}]);
search.Fits=height(runs); search.FitSec=sum(runs.FitSec); search.TrainFemSec=sum(times.AwakeFemSec); search.ValidationFemSec=valCost;
search.TotalSec=search.TrainFemSec+valCost+search.FitSec+search.LoadSec;
search.BreakEven=ceil(search.TotalSec/(femSec-search.RbfSingleSec));
search.BreakEvenExisting=ceil((search.FitSec+search.LoadSec)/(femSec-search.RbfSingleSec));
env=load(fullfile(out,'environment.mat'),'metadata');
search.ElapsedFromFirstStudyStartSec=posixtime(datetime('now','TimeZone','UTC'))-env.metadata.startedPosix;
writetable(runs,fullfile(out,'run_results.csv'));
writetable(vertcat(observations{:}),fullfile(out,'test_frequencies.csv'));
writetable(groups,fullfile(out,'configuration_summary.csv'));
writetable(winners,fullfile(out,'selected_by_size.csv'));
writetable(search,fullfile(out,'amortisation_gesamtsuche.csv'));
disp(winners(:,{'N','K','Sigma','mean_ValP95Pct','mean_TestMedianPct','mean_TestP95Pct','FitSecSeed42','RbfSingleSec','BreakEvenFixed'}));
disp(search);
end
