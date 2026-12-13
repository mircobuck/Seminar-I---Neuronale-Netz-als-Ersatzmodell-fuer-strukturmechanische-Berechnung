% From Code v2: run("studies/stepped_beam_experts/runStepExpertCurve.m")
expertCurve(fileparts(fileparts(fileparts(mfilename('fullpath')))))

function expertCurve(root)
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
source = fullfile(root,'experiments','stepped_beam_learningcurve');
T = stepstudy.curveReferences(root,source,0,true);
prev = maxNumCompThreads(1);
restoreThreads = onCleanup(@() maxNumCompThreads(prev));
[a,q,features,B,mode,family,order,F] = stepExpertData(T);
out = fullfile(root,'experiments','stepped_beam_expert_curve');
splits = stepstudy.curveSplits();
seeds = 42:44;
models = ["Baseline","Shared","Experts"];
rows = cell(numel(splits),numel(seeds));
fits = rows;
flat = @(M) reshape(M.',[],1);
for i=1:numel(splits)
    s = splits(i);
    train = s.train;
    assert(numel(unique(train))==s.n && all(ismember(train,a)) && isequal(q,s.test))
    for j=1:numel(seeds)
        seed = seeds(j);
        [P,fits{i,j}] = fitStepExpertModels(features,B,order,family,train,q,F(train,:),seed);
        tile = @(v) repmat(v,6*numel(q),1);
        rows{i,j} = table(tile(s.n),tile(s.selection),tile(seed),repelem(q,6), ...
            repmat((1:6)',numel(q),1),flat(mode(q,:)),flat(family(q,:)),flat(B(q,:)), ...
            flat(F(q,:)),flat(P(:,:,1)),flat(P(:,:,2)),flat(P(:,:,3)), ...
            'VariableNames',{'nTrain','selection','seed','beam','rank','mode1D','family', ...
            'beamHz','solidHz','Baseline','Shared','Experts'});
    end
    fprintf('N=%d, selection %d, %d starts done\n',s.n,s.selection,numel(seeds))
end
keys = ["nTrain","selection","seed","beam","rank"];
pred = sortrows(vertcat(rows{:}),keys);
% Keep fitted parameters available for direct reproduction of every row.
if ~isfolder(out), mkdir(out), end
save(fullfile(out,'models.mat'),'fits','splits','seeds')
writetable(pred,fullfile(out,'predictions.csv'))
ref = sortrows(readtable(fullfile(source,'predictions.csv'),'TextType','string'),keys);
assert(isequal(ref(:,keys),pred(:,keys)) && isequal(ref.family1D,pred.mode1D))
assert(max(abs(ref.solidHz-pred.solidHz))<1e-8 && max(abs(ref.Beam1DHz-pred.beamHz))<1e-8)
baseDelta = max(abs(ref.MultiFidelityMLPHz-pred.Baseline));
old = readtable(fullfile(root,'experiments','stepped_beam_experts','predictions.csv'),'TextType','string');
old = sortrows(old(old.fold==0,:),keys(3:end));
p = pred(pred.nTrain==384,:);
assert(isequal(old(:,keys(3:end)),p(:,keys(3:end))) && isequal(old.mode1D,p.mode1D))
endDelta = max(abs(old{:,models}-p{:,models}),[],1);
fprintf('Max baseline difference = %.9g Hz. At N=384: %.9g / %.9g / %.9g Hz.\n',baseDelta,endDelta)
assert(max([baseDelta,endDelta])<1e-6,'Archived results not reproduced.')
runs = cell(numel(rows),numel(models));
for m=1:numel(models)
    model = models(m);
    for j=1:numel(rows)
        r = rows{j};
        freq = reshape(r.(model),6,[]);
        e = reshape(100*abs(r.(model)./r.solidHz-1),6,[]);
        stat = surrogate.study.summarizeErrors(e);
        runs{j,m} = table(r.nTrain(1),r.selection(1),r.seed(1),model,stat.mean,stat.p95, ...
            stat.maximum,nnz(max(e,[],1)<=1),nnz(any(diff(freq,1,1)<0,1)), ...
            'VariableNames',{'nTrain','selection','seed','model','mapePct','p95Pct','maxPct', ...
            'allSixWithin1Pct','unsortedBeams'});
    end
end
runs = sortrows(vertcat(runs{:}),["nTrain","selection","seed","model"]);
writetable(runs,fullfile(out,'by_run.csv'))
% Mean of per-run metrics, except for extrema. Never average predictions.
sizes = unique([splits.n]);
stats = cell(numel(models),numel(sizes));
for k=1:numel(sizes)
    for m=1:numel(models)
        r = runs(runs.nTrain==sizes(k) & runs.model==models(m),:);
        stats{m,k} = table(sizes(k),models(m),height(r),mean(r.mapePct),mean(r.p95Pct), ...
            max(r.maxPct),mean(r.allSixWithin1Pct),mean(r.unsortedBeams), ...
            min(r.mapePct),max(r.mapePct),'VariableNames',{'nTrain','model','nRuns', ...
            'mapePct','p95Pct','maxPct','allSixWithin1Pct','unsortedBeams','minMapePct','maxMapePct'});
    end
end
stats = vertcat(stats{:});
writetable(stats,fullfile(out,'summary.csv'))
disp(stats)
end
