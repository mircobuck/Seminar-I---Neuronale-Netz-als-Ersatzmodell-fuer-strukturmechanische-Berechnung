function records = trainSet(D,F,fold)
%trainSet Select each architecture on complete beams, then fit three starts.
% Control uses the PINN width even if another width would favor the control.
methods = ["deeponet","pinn","control"];
widths = [12 24];
seeds = 42:44;
records = cell(3,1);
for m = 1:3
    method = methods(m);
    candidates = 1:2;
    if method=="control", candidates = records{2}.candidate; end
    log = zeros(numel(candidates)*12,8);
    i = 0;
    clockSearch = tic;
    for k = 1:4
        train = fold~=k;
        A = freqstudy.rows(D,train);
        B = freqstudy.rows(D,~train);
        for c = candidates
            for seed = seeds
                tick = tic;
                net = freqnet.fit(A,F(train,:),method,widths(c),seed);
                score = freqstudy.measure(freqnet.predict(net,B),F(~train,:));
                i = i+1;
                log(i,:) = [c seed k score([1 3]) toc(tick) net.flag net.iterations];
            end
        end
    end
    scores = zeros(numel(candidates),3);
    for j = 1:numel(candidates)
        scores(j,:) = [mean(log(log(:,1)==candidates(j),4:5),1),candidates(j)];
    end
    scores = sortrows(scores);
    r.searchSeconds = toc(clockSearch);
    r.candidate = scores(1,3);
    r.cvMapePct = scores(1,1);
    r.cvP95Pct = scores(1,2);
    r.width = widths(r.candidate);
    r.method = method;
    r.seeds = seeds;
    r.nets = cell(1,3);
    r.fitSeconds = zeros(1,3);
    r.validation = log;
    for j = 1:3
        tick = tic;
        r.nets{j} = freqnet.fit(D,F,method,r.width,seeds(j));
        r.fitSeconds(j) = toc(tick);
    end
    records{m} = r;
end
end
