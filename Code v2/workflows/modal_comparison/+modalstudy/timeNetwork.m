function b = timeNetwork(model,data)
batch = struct('inputParameters',data.inputParameters,'parameterNames',data.parameterNames, ...
    'parameterUnits',data.parameterUnits,'caseIds',data.caseIds);
one = batch;
one.inputParameters = batch.inputParameters(1,:);
one.caseIds = batch.caseIds(1);
surrogate.predictModel(model,one);
surrogate.predictModel(model,batch);
b.singleSeconds = zeros(numel(batch.caseIds),30);
b.batchSeconds = zeros(30,1);
for r = 1:30
    for j = 1:numel(batch.caseIds)
        one.inputParameters = batch.inputParameters(j,:);
        one.caseIds = batch.caseIds(j);
        timer = tic;
        surrogate.predictModel(model,one);
        b.singleSeconds(j,r) = toc(timer);
    end
    timer = tic;
    surrogate.predictModel(model,batch);
    b.batchSeconds(r) = toc(timer);
end
end
