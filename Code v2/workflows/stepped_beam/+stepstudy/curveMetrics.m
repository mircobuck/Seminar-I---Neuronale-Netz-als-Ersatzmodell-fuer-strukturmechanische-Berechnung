function summary = curveMetrics(pred,out)
%curveMetrics Reduce predictions within runs before averaging run metrics.
% Per-beam wins use the mean absolute errors, not an ensemble prediction.
models = ["Beam1D" "DirectMLP" "ScaledMLP" "MultiFidelityMLP" ...
    "MeanCorrection" "LinearCorrection"];
sizes = [24 48 96 192 384];
pred = sortrows(pred,{'nTrain','selection','seed','beam','rank'});
nBeam = 96;
nRows = 6*nBeam;
nRuns = height(pred)/nRows;
id = pred(1:nRows:end,{'nTrain','selection','seed'});
assert(nRuns==51 && height(unique(id))==nRuns && ...
    isequal(pred(:,1:3),id(repelem((1:nRuns)',nRows),:)) && ...
    isequal(pred.beam,repmat(repelem((385:480)',6),nRuns,1)) && ...
    isequal(pred.rank,repmat((1:6)',nRuns*nBeam,1)) && ...
    isequal(pred.solidHz,repmat(pred.solidHz(1:nRows),nRuns,1)) && ...
    isequal(pred.group,repmat(pred.group(1:nRows),nRuns,1)), ...
    'stepstudy:Holdout','All fits must use exactly the same 96 held-out beams.')
group = pred.group(1:6:nRows);
byRun = cell(numel(models),1);
byBeam = cell(numel(sizes),1);
byRank = cell(numel(sizes),1);
byStep = cell(numel(sizes),1);
for j=1:numel(sizes)
    byBeam{j} = table(repmat(sizes(j),nBeam,1),(385:480)',group, ...
        'VariableNames',{'nTrain','beam','group'});
    byRank{j} = table(repmat(sizes(j),6,1),(1:6)','VariableNames',{'nTrain','rank'});
    byStep{j} = table(repmat(sizes(j),3,1),["strong";"medium";"weak"], ...
        'VariableNames',{'nTrain','step'});
end
for m=1:numel(models)
    name = models(m);
    y = pred.(name+"Hz");
    E = reshape(100*abs(y./pred.solidHz-1),6,nBeam,nRuns);
    Y = reshape(y,6,nBeam,nRuns);
    metrics = zeros(nRuns,8);
    for k=1:nRuns
        e = E(:,:,k);
        stat = surrogate.study.summarizeErrors(e);
        worst = surrogate.study.summarizeErrors(max(e,[],1));
        metrics(k,:) = [stat.mean,stat.median,stat.p95,stat.maximum,worst.p95, ...
            nnz(max(e,[],1)<=1),nnz(any(diff(Y(:,:,k),1,1)<0,1)),nnz(Y(:,:,k)<=0)];
    end
    byRun{m} = [id,table(repmat(name,nRuns,1),'VariableNames',{'model'}), ...
        array2table(metrics,'VariableNames',{'mapePct','medianPct','p95Pct', ...
        'maxPct','p95BeamMaxPct','allSixWithin1Pct','unsortedBeams','nonPositiveHz'})];
    for j=1:numel(sizes)
        e = mean(E(:,:,id.nTrain==sizes(j)),3);
        byBeam{j}.(name+"Pct") = mean(e,1)';
        byRank{j}.(name+"Pct") = mean(e,2);
        byStep{j}.(name+"Pct") = accumarray(group,mean(e,1)',[3 1],@mean);
    end
end
byRun = vertcat(byRun{:});
summary = cell(numel(models),numel(sizes));
for j=1:numel(sizes)
    b = byBeam{j};
    for m=1:numel(models)
        model = models(m);
        s = byRun(byRun.model==model & byRun.nTrain==sizes(j),:);
        beats = b.(model+"Pct") < b.Beam1DPct;
        summary{m,j} = table(sizes(j),model,mean(s.mapePct),min(s.mapePct),max(s.mapePct), ...
            mean(s.p95Pct),max(s.maxPct),mean(s.p95BeamMaxPct),mean(s.allSixWithin1Pct), ...
            nnz(beats),nnz(beats & group==1), ...
            'VariableNames',{'nTrain','model','mapePct','minMapePct','maxMapePct', ...
            'p95Pct','maxPct','p95BeamMaxPct','allSixWithin1Pct','beats1D','beats1DStrong'});
    end
end
summary = vertcat(summary{:});
writetable(vertcat(byBeam{:}),fullfile(out,'by_beam.csv'))
writetable(vertcat(byRank{:}),fullfile(out,'by_rank.csv'))
writetable(vertcat(byStep{:}),fullfile(out,'by_step.csv'))
writetable(byRun,fullfile(out,'by_run.csv'))
writetable(summary,fullfile(out,'summary.csv'))
end
