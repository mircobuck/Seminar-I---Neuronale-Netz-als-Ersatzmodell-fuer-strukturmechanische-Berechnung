function [predictions,times] = forecast(base,out,pairs)
%forecast Use all frozen models on identical, previously unseen input pairs.
old = maxNumCompThreads(1);
restore = onCleanup(@()maxNumCompThreads(old));
records = cell(36,1);
timing = cell(16,1);
p = 0;
t = 0;
for g = ["uniform","stepped"]
    rows = pairs.geometry==g;
    X = pairs{rows,4:11};
    D = freqstudy.features(X);
    for method = ["mlp","pod_mlp","gpr","pod_gpr","rbf","deeponet","pinn","control"]
        [nets,predict] = freqsweep.bundle(base,out,g,method);
        for j = 1:numel(nets)
            net = nets{j};
            key = table(g,method,net.seed,'VariableNames',{'geometry','method','seed'});
            pred = predict(net,D);
            p = p+1;
            records{p} = [repmat(key,height(X),1),pairs(rows,"pair"), ...
                array2table(pred,'VariableNames',"predHz"+(1:6))];
            if j==1
                t = t+1;
                timing{t} = [key,timeOneModel(net,predict,X,pred)];
            end
        end
    end
end
assert(p==36 && t==16)
predictions = vertcat(records{:});
times = vertcat(timing{:});
end

function elapsed = timeOneModel(net,predict,X,expected)
% Include 1D solves and mode features in every call, even after warm-up.
samples = zeros(12,30);
pos = round(linspace(1,height(X),12));
for i = 1:12
    x = X(pos(i),:);
    one = predict(net,freqstudy.features(x));
    assert(max(abs(one./expected(pos(i),:)-1))<1e-6)
    for rep = 1:30
        timer = tic;
        predict(net,freqstudy.features(x));
        samples(i,rep) = toc(timer);
    end
end
batch = zeros(3,1);
for i = 1:3
    timer = tic;
    predict(net,freqstudy.features(X));
    batch(i) = toc(timer);
end
elapsed = table(median(median(samples,2)),median(batch), ...
    'VariableNames',{'predictSeconds','batchSeconds'});
end
