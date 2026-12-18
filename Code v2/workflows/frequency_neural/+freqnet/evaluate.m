function evaluate(base,out)
%evaluate Only frozen training bundles can reach the old and new test cases.
freqnet.freeze(base,out,true)
extended = freqnet.longBudget(base,out);
[D,F,T] = freqstudy.data(base,"test");
C = readtable(fullfile(out,'choices.csv'),'TextType','string');
split = ["main";"gap";"extra"];
labels = {'mapePct','medianPct','p95Pct','maxPct','maeHz','allSixWithin1Pct','unsortedBeams','nonpositive'};
predictions = cell(3*height(C),1);
summary = predictions;
extra = cell(18,1);
z = 0;
u = 0;
geometries = ["uniform","stepped"];
for i = 1:2
    g = geometries(i);
    idx = T.geometry==g;
    Q = freqstudy.rows(D,idx);
    ref = F(idx,:);
    meta = T(idx,{'pair','split','group'});
    for id = unique(C.id(C.geometry==g))'
        group = C(C.id==id,:);
        bundle = load(fullfile(out,'models',id+".mat"),'records');
        for m = 1:3
            r = bundle.records{m};
            assert(r.method==group.method(m) && r.candidate==group.candidate(m))
            for k = 1:3
                key = group(m,1:6);
                key.seed = r.seeds(k);
                assert(r.nets{k}.seed==key.seed && r.nets{k}.method==key.method)
                P = freqnet.predict(r.nets{k},Q);
                z = z+1;
                predictions{z} = [repmat(key,height(meta),1),meta,array2table(P,'VariableNames',"predHz"+(1:6))];
                summary{z} = scores(P,ref,meta,key,split,labels);
                if key.nTrain==384
                    net = extended{i,m,k};
                    assert(net.seed==key.seed && net.method==key.method)
                    long = freqnet.predict(net,Q);
                    key.flag = net.flag;
                    key.iterations = net.iterations;
                    key.extraSeconds = net.extraSeconds;
                    u = u+1;
                    extra{u} = scores(long,ref,meta,key,split,labels);
                end
            end
        end
    end
end
assert(z==306 && u==18)
writetable(vertcat(predictions{:}),fullfile(out,'predictions.csv'))
writetable(vertcat(summary{:}),fullfile(out,'summary_matlab.csv'))
writetable(vertcat(extra{:}),fullfile(out,'long_budget.csv'))
freqnet.diagnostics(base,out,T)
end

function rows = scores(P,F,meta,key,split,labels)
M = zeros(3,8);
for j = 1:3
    a = meta.split==split(j);
    M(j,:) = freqstudy.measure(P(a,:),F(a,:));
end
rows = [repmat(key,3,1),table(split),array2table(M,'VariableNames',labels)];
end
