function T=folds(group)
% Each sequence is nested. Divide every 24-beam block equally by strength.
s=RandStream('mt19937ar','Seed',20270104);
fold=zeros(384,1);
for b=1:16
    block=(b-1)*24+(1:24);
    for g=1:3
        ids=block(group(block)==g);
        assert(numel(ids)==8)
        fold(ids(randperm(s,8)))=repelem(1:4,2);
    end
end
splits=stepstudy.curveSplits(); rows=cell(numel(splits),1);
for j=1:numel(splits)
    a=splits(j); pair=a.train;
    rows{j}=table(repmat(a.n,a.n,1),repmat(a.selection,a.n,1),pair,fold(pair), ...
        'VariableNames',{'nTrain','selection','pair','fold'});
end
T=vertcat(rows{:});
end
