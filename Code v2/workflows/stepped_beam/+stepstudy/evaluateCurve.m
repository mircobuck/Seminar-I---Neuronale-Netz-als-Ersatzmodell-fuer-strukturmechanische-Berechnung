function summary = evaluateCurve(T,out)
%evaluateCurve Fixed test set, three initializations, four nested designs.
assert(height(T)==480 && isequal(T.beam,(1:480)') && ...
    all(T.split(1:384)=="train") && all(T.split(385:end)=="test"), ...
    'stepstudy:Split','Unexpected training/test split.')
X = T{:,2:9};
F = T{:,cellstr("solidHz"+(1:6))};
[B,family] = stepstudy.beam(X);
splits = stepstudy.curveSplits();
seeds = 42:44;
nRuns = numel(splits)*numel(seeds);
runs = cell(nRuns,1);
trainRows = cell(numel(splits),1);
fitInfo = zeros(nRuns,7);
count = 0;
for k=1:numel(splits)
    s = splits(k);
    a = s.train;
    q = s.test;
    trainRows{k} = table(repmat(s.n,s.n,1),repmat(s.selection,s.n,1),a, ...
        'VariableNames',{'nTrain','selection','beam'});
    for seed=seeds
        count = count+1;
        start = tic;
        [P,flags] = stepstudy.predictSplit(X(a,:),F(a,:),B(a,:),X(q,:),B(q,:),seed);
        fitInfo(count,:) = [s.n,s.selection,seed,flags,toc(start)];
        runs{count} = predictionTable(P,s,seed,T.group(q),family(q,:),F(q,:));
    end
    fprintf('Train %3d | design %d | %d/%d fits\n',s.n,s.selection,3*count,3*nRuns)
end
pred = vertcat(runs{:});
fits = array2table(fitInfo,'VariableNames',{'nTrain','selection','seed', ...
    'DirectMLP','ScaledMLP','MultiFidelityMLP','seconds'});
writetable(vertcat(trainRows{:}),fullfile(out,'training_ids.csv'))
writetable(fits,fullfile(out,'optimizer.csv'))
writetable(pred,fullfile(out,'predictions.csv'))
fprintf('Optimizer exits at limit: %d / %d\n',nnz(fitInfo(:,4:6)==0),3*nRuns)
summary = stepstudy.curveMetrics(pred,out);
disp(summary(:,{'nTrain','model','mapePct','p95Pct','maxPct','beats1D'}))
end

function pred = predictionTable(P,s,seed,group,family,F)
[rank,beam] = ndgrid(1:6,s.test);
values = @(x) reshape(x.',[],1);
constant = @(x) repmat(x,numel(F),1);
pred = table(constant(s.n),constant(s.selection),constant(seed),beam(:), ...
    repelem(group,6),rank(:),values(family),values(F), ...
    'VariableNames',{'nTrain','selection','seed','beam','group','rank','family1D','solidHz'});
for name=string(fieldnames(P))'
    y = P.(name);
    assert(isequal(size(y),size(F)) && all(isfinite(y),'all'), ...
        'stepstudy:Prediction','Invalid predictions for %s.',name)
    pred.(name+"Hz") = values(y);
end
end
