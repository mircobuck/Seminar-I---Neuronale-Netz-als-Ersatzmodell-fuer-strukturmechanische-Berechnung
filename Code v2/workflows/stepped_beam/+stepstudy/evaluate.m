function [summary,byBeam,byRank] = evaluate(T,outDir)
%evaluate Three fixed restarts of leave-one-beam-out validation.
X = T{:,2:9};
F = T{:,cellstr("solidHz"+(1:6))};
n = size(X,1);
assert(n==24 && isequal(T.beam,(1:n)') && size(unique(X,'rows'),1)==n && ...
    all(isfinite(F) & F>0,'all') && all(diff(F,1,2)>=0,'all'), ...
    'stepstudy:Data','Expected 24 unique beams with six sorted frequencies.')
start = tic;
[B,family] = stepstudy.beam(X);
fprintf('1D all beams: %.4f s. Max change at p=16: %.3g %%\n', ...
    toc(start),max(abs(stepstudy.beam(X,16)./B-1),[],'all')*100)
seeds = 42:44;
nSeeds = numel(seeds);
runs = cell(nSeeds,1);
flags = zeros(n,3,nSeeds);
for j=1:nSeeds
    timer = tic;
    rows = cell(n,1);
    for i=1:n
        [rows{i},flags(i,:,j)] = stepstudy.predictOne(X,F,B,i,seeds(j));
        if mod(i,6)==0
            fprintf('Seed %d | %02d/%02d folds | %.2f s\n',seeds(j),i,n,toc(timer))
        end
    end
    runs{j} = vertcat(rows{:});
end

% One row per (seed, held-out beam, frequency rank), not six training rows.
[rank,beam,seed] = ndgrid(1:6,1:n,seeds);
pred = table(seed(:),beam(:),rank(:),'VariableNames',{'seed','beam','rank'});
pred.solidHz = repmat(reshape(F',[],1),nSeeds,1);
pred.family1D = repmat(reshape(family.',[],1),nSeeds,1);
byBeam = table(T.beam,'VariableNames',{'beam'});
byRank = table((1:6)','VariableNames',{'rank'});
models = string(fieldnames(runs{1}));
perSeed = cell(numel(models),nSeeds);
allRows = vertcat(runs{:});
for m=1:numel(models)
    name = models(m);
    y = vertcat(allRows.(name));
    assert(all(isfinite(y),'all'),'stepstudy:Prediction','Nonfinite prediction for %s.',name)
    pred.(name+"Hz") = reshape(y',[],1);
    e = 100*abs(y./repmat(F,nSeeds,1)-1);
    pred.(name+"Pct") = reshape(e',[],1);
    avg = mean(reshape(e',6,n,nSeeds),3);
    byBeam.(name+"Pct") = mean(avg,1)';
    byRank.(name+"Pct") = mean(avg,2);
    for j=1:nSeeds
        idx = (j-1)*n+(1:n);
        stats = surrogate.study.summarizeErrors(e(idx,:));
        worst = surrogate.study.summarizeErrors(max(e(idx,:),[],2));
        perSeed{m,j} = table(name,seeds(j),stats.mean,stats.median,stats.p95, ...
            stats.maximum,worst.p95,nnz(any(diff(y(idx,:),1,2)<0,2)),nnz(y(idx,:)<=0), ...
            'VariableNames',{'method','seed','mapePct','medianPct','p95Pct','maxPct', ...
            'p95BeamMaxPct','unsortedBeams','nonPositiveHz'});
    end
end
perSeed = vertcat(perSeed{:});
summary = [table(models,'VariableNames',{'method'}), ...
    array2table(zeros(numel(models),8),'VariableNames',{'mapePct','minSeedMapePct', ...
    'maxSeedMapePct','medianPct','p95Pct','worstPct','p95BeamMaxPct','beatsBeam1D'})];
for m=1:numel(models)
    s = perSeed(perSeed.method==models(m),:);
    summary.mapePct(m) = mean(s.mapePct);
    summary.minSeedMapePct(m) = min(s.mapePct);
    summary.maxSeedMapePct(m) = max(s.mapePct);
    summary.medianPct(m) = mean(s.medianPct);
    summary.p95Pct(m) = mean(s.p95Pct);
    summary.worstPct(m) = max(s.maxPct);
    summary.p95BeamMaxPct(m) = mean(s.p95BeamMaxPct);
    summary.beatsBeam1D(m) = nnz(byBeam.(models(m)+"Pct")<byBeam.Beam1DPct);
end
[beam,seed] = ndgrid(1:n,seeds);
optim = table(beam(:),seed(:),'VariableNames',{'beam','seed'});
optim = [optim,array2table(reshape(permute(flags,[1 3 2]),[],3), ...
    'VariableNames',{'DirectMLP','ScaledMLP','MultiFidelityMLP'})];
fprintf('Optimizer exits at limit: %d / %d\n',nnz(flags==0),numel(flags))
writetable(optim,fullfile(outDir,'optimizer.csv'))
writetable(pred,fullfile(outDir,'predictions.csv'))
writetable(perSeed,fullfile(outDir,'by_seed.csv'))
writetable(byBeam,fullfile(outDir,'by_beam.csv'))
writetable(byRank,fullfile(outDir,'by_rank.csv'))
writetable(summary,fullfile(outDir,'summary.csv'))
disp(summary)
end
