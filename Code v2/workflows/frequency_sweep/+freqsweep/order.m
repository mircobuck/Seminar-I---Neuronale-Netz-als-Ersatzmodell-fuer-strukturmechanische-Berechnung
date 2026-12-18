function R = order(C,runs)
%order Compare complete, equally sized sets of folds at one budget.
assert(isscalar(unique(runs.budget)) && isequal(sort(C.id),unique(runs.candidate)))
n = 4*numel(unique(runs.seed));
assert(height(unique(runs(:,1:3)))==n*height(C) && height(runs)==n*height(C))
scores = zeros(height(C),5);
for i = 1:height(C)
    a = runs.candidate==C.id(i);
    assert(nnz(a)==n && all(runs.flag(a)>=0) && all(isfinite(runs.mapePct(a))))
    scores(i,:) = [mean(runs.mapePct(a)),mean(runs.p95Pct(a)), ...
        mean(runs.lambdaMapePct(a)),mean(runs.seconds(a)),mean(runs.parameters(a))];
end
R = [C,array2table(scores,'VariableNames',{'cvMapePct','cvP95Pct','cvLambdaPct','meanSeconds','parameters'})];
R = sortrows(R,{'cvMapePct','cvP95Pct','id'});
end
