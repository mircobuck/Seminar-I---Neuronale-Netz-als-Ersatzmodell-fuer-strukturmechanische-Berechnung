function r=oneJob(D,F,fold,method,variant,train,choice)
if ~train
    r=freqstudy.select(D,F,fold,method,variant);
    return
end
seed=0;
if ismember(method,["mlp","pod_mlp","shared","experts"]), seed=42:44; end
c=freqstudy.candidates(method);
models=cell(size(seed)); times=zeros(size(seed));
for i=1:numel(seed)
    timer=tic;
    models{i}=freqstudy.fit(D,F,method,variant,c(choice),seed(i));
    times(i)=toc(timer);
    freqstudy.predict(models{i},freqstudy.rows(D,1:2));
end
r=struct('candidate',choice,'seeds',seed,'nets',{models},'fitSeconds',times);
end
