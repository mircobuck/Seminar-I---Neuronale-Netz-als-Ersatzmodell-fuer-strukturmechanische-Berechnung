function result=select(D,F,fold,method,variant)
% Compare candidates using out-of-fold predictions on complete beams only.
% A candidate with any failed fold is never selected on a subset of folds.
t=tic;
cfg=freqstudy.candidates(method);
neural=ismember(method,["mlp","pod_mlp"]);
for k=1:4
    a=fold~=k;
    train{k}=freqstudy.rows(D,a); %#ok<AGROW>
    query{k}=freqstudy.rows(D,~a); %#ok<AGROW>
    assert(nnz(~a)*4==numel(fold),'frequency:UnbalancedFold','Expected equal folds.')
end
records=zeros(4*(numel(cfg)+4*neural),7);
failures=strings(size(records,1),1); z=0;
seed=42*double(neural);
first=true;
pool=1:numel(cfg);
while true
    for c=pool
        for s=seed
            for k=1:4
                a=fold~=k;
                tick=tic; z=z+1;
                metric=[NaN NaN NaN]; flag=NaN;
                try
                    net=freqstudy.fit(train{k},F(a,:),method,variant,cfg(c),s);
                    y=freqstudy.predict(net,query{k});
                    metric=freqstudy.measure(y,F(~a,:));
                    if ~isempty(net.flag), flag=min(net.flag,[],'omitnan'); end
                catch ex
                    failures(z)=string(ex.identifier)+" "+string(ex.message);
                end
                records(z,:)=[c,s,k,metric(1),metric(3),toc(tick),flag];
            end
        end
    end
    score=inf(numel(pool),3);
    for j=1:numel(pool)
        mask=records(:,1)==pool(j);
        if any(failures(mask)~=""), continue; end
        score(j,:)=[mean(records(mask,[4 5]),1),pool(j)];
    end
    score=sortrows(score,[1 2 3]);
    valid=score(isfinite(score(:,1)),:);
    if isempty(valid)
        winner=NaN; err=[NaN NaN]; break
    end
    if first && neural
        first=false;
        pool=valid(1:min(2,end),3)';
        seed=[43 44];
    else
        winner=valid(1,3); err=valid(1,1:2); break
    end
end
result=struct('candidate',winner,'cvMapePct',err(1),'cvP95Pct',err(2), ...
    'searchSeconds',toc(t),'records',records(1:z,:),'failures',failures(1:z));
end
