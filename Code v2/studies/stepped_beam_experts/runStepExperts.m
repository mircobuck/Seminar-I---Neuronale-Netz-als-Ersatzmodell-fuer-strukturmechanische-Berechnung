% From Code v2: run("studies/stepped_beam_experts/runStepExperts.m")
compareExperts(fileparts(fileparts(fileparts(mfilename('fullpath')))))

function compareExperts(root)
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
source = fullfile(root,'experiments','stepped_beam_learningcurve');
T = stepstudy.curveReferences(root,source,0,true);
prev = maxNumCompThreads(1);
restoreThreads = onCleanup(@() maxNumCompThreads(prev));
[a,q,features,B,mode,family,order,F] = stepExpertData(T);
out = fullfile(root,'experiments','stepped_beam_experts');
% Four disjoint groups of 96 training beams, then the original holdout.
seeds = 42:44;
models = ["Baseline","Shared","Experts"];
rows = cell(5,3);
fits = cell(5,3);
for fold = [1:4 0]
    if fold==0
        train = a;
        test = q;
    else
        test = (96*(fold-1)+(1:96))';
        train = setdiff(a,test);
    end
    assert(isempty(intersect(train,test)) && all(ismember(train,a)))
    for j = 1:numel(seeds)
        seed = seeds(j);
        [P,state] = fitStepExpertModels(features,B,order,family,train,test,F(train,:),seed);
        fits{fold+1,j} = state;
        flat = @(M) reshape(M.',[],1);
        rows{fold+1,j} = table(repmat(fold,576,1),repmat(seed,576,1),repelem(test,6), ...
            repmat((1:6)',96,1),flat(mode(test,:)),flat(family(test,:)),flat(B(test,:)), ...
            flat(F(test,:)),flat(P(:,:,1)),flat(P(:,:,2)),flat(P(:,:,3)), ...
            'VariableNames',{'fold','seed','beam','rank','mode1D','family','beamHz', ...
            'solidHz','Baseline','Shared','Experts'});
    end
    fprintf('Fold %d: %d training beams, %d scored beams\n',fold,numel(train),numel(test))
end
pred = vertcat(rows{:});
holdout = pred(pred.fold==0,:);
ref = readtable(fullfile(source,'predictions.csv'),'TextType','string');
ref = sortrows(ref(ref.nTrain==384,:),{'seed','beam','rank'});
keys = ["seed","beam","rank"];
assert(isequal(ref(:,keys),holdout(:,keys)) && isequal(ref.family1D,holdout.mode1D))
assert(max(abs(ref.solidHz-holdout.solidHz))<1e-8 && max(abs(ref.Beam1DHz-holdout.beamHz))<1e-8)
deltaHz = max(abs(ref.MultiFidelityMLPHz-holdout.Baseline));
fprintf('Baseline vs. previous test: %.9g Hz max difference\n',deltaHz)
assert(deltaHz<1e-6,'Archived holdout baseline not reproduced.')
% Average each fit's metrics. Fold 0 is scored separately from the training folds.
runs = cell(numel(rows),numel(models));
byFamily = cell(4,numel(models));
families = ["By","Bz","T","A"];
for m = 1:numel(models)
    model = models(m);
    for j = 1:numel(rows)
        r = rows{j};
        freq = reshape(r.(model),6,[]);
        e = reshape(100*abs(r.(model)./r.solidHz-1),6,[]);
        stat = surrogate.study.summarizeErrors(e);
        runs{j,m} = table(r.fold(1),model,r.seed(1),stat.mean,stat.p95,stat.maximum, ...
            nnz(max(e,[],1)<=1),nnz(any(diff(freq,1,1)<0,1)), ...
            'VariableNames',{'fold','model','seed','mapePct','p95Pct','maxPct', ...
            'allSixWithin1Pct','unsortedBeams'});
    end
    err = 100*abs(holdout.(model)./holdout.solidHz-1);
    for f = 1:4
        label = families(f);
        nTrain = nnz(family(a,:)==label);
        nTest = nnz(family(q,:)==label);
        byFamily{f,m} = table(model,label,nTrain,nTest,mean(err(holdout.family==label)), ...
            'VariableNames',{'model','family','nTrain','nTest','mapePct'});
    end
end
byFamily = vertcat(byFamily{:});
runs = vertcat(runs{:});
testRuns = runs(runs.fold==0,:);
cvRuns = runs(runs.fold>0,:);
stats = groupsummary(testRuns,"model","mean",["mapePct","p95Pct","allSixWithin1Pct"]);
peaks = groupsummary(testRuns,"model","max","maxPct");
stats = join(stats,peaks(:,["model","max_maxPct"]));
disp(stats)
disp(byFamily)
disp(groupsummary(cvRuns,"model","mean",["mapePct","p95Pct"]))
if ~isfolder(out), mkdir(out), end
writetable(stats,fullfile(out,'summary.csv'))
writetable(testRuns,fullfile(out,'by_run.csv'))
writetable(byFamily,fullfile(out,'by_family.csv'))
writetable(cvRuns,fullfile(out,'cross_validation.csv'))
writetable(pred,fullfile(out,'predictions.csv'))
save(fullfile(out,'models.mat'),'fits','seeds','deltaHz')
end
