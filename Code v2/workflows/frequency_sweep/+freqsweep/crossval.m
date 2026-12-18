function runs = crossval(data,C,seeds,budget,workers)
%crossval Hold out whole beams. All candidates share starts and folds.
arguments
    data (1,1) struct
    C table
    seeds (1,:) double
    budget (1,1) double
    workers (1,1) double
end
fold = data.fold;
assert(isequal(unique(fold),(1:4)') && numel(fold)==size(data.F,1))
sets = cell(4,1);
for k = 1:4
    a = fold~=k;
    sets{k} = struct('fit',freqstudy.rows(data.D,a),'Y',data.F(a,:), ...
        'valid',freqstudy.rows(data.D,~a),'ref',data.F(~a,:));
end
configs = table2struct(C);
nFits = height(C)*4*numel(seeds);
values = zeros(nFits,13);
parfor (i = 1:nFits,workers)
    k = 1+mod(i-1,4);
    s = seeds(1+mod(floor((i-1)/4),numel(seeds)));
    c = configs(ceil(i/(4*numel(seeds))));
    part = sets{k};
    net = freqsweep.fit(part.fit,part.Y,c,s,budget);
    P = freqsweep.predict(net,part.valid);
    m = freqstudy.measure(P,part.ref);
    e = mean(100*abs((P./part.ref).^2-1),'all');
    values(i,:) = [c.id,s,k,budget,m(1),m(3),e,net.seconds,net.iterations, ...
        net.calls,net.flag,net.loss,numel(net.w)];
end
runs = array2table(values,'VariableNames',{'candidate','seed','fold','budget','mapePct', ...
    'p95Pct','lambdaMapePct','seconds','iterations','calls','flag','loss','parameters'});
end
