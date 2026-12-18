function evaluate(base,out)
%evaluate Score all frozen starts against historical held-out references.
freqsweep.freeze(base,out,true)
[D,F,T] = freqstudy.data(base,"test");
C = readtable(fullfile(out,"choices.csv"),'TextType','string');
predictions = cell(3*height(C),1);
summary = predictions;
scaled = cell(18,1);
z = 0;
u = 0;
for g = ["uniform","stepped"]
    ix = T.geometry==g;
    Q = freqstudy.rows(D,ix);
    reference = F(ix,:);
    meta = T(ix,{'pair','split','group'});
    main = freqstudy.rows(Q,meta.split=="main");
    for i = find(C.geometry==g)'
        b = load(fullfile(out,"models",C.id(i)+".mat"),'models','choices');
        row = find(b.choices.method==C.method(i));
        assert(isscalar(row) && b.choices.id(row)==C.candidate(i))
        for k = 1:3
            net = b.models{row,k};
            key = C(i,1:6);
            key.seed = net.seed;
            assert(net.seed==41+k && net.config.id==key.candidate && net.config.beta==C.beta(i))
            P = freqsweep.predict(net,Q);
            z = z+1;
            predictions{z} = [repmat(key,height(meta),1),meta,array2table(P,'VariableNames',"predHz"+(1:6))];
            summary{z} = scores(key,meta,P,reference);
            if key.nTrain==384
                u = u+1;
                names = key(:,{'geometry','method','seed'});
                scaled{u} = [repmat(names,4,1),freqsweep.scaling(net,main)];
            end
        end
    end
end
assert(z==306 && u==18)
writetable(vertcat(predictions{:}),fullfile(out,'predictions.csv'))
writetable(vertcat(summary{:}),fullfile(out,'summary_matlab.csv'))
writetable(vertcat(scaled{:}),fullfile(out,'scaling.csv'))
end

function rows = scores(key,meta,P,ref)
split = ["main";"gap";"extra"];
labels = {'mapePct','medianPct','p95Pct','maxPct','maeHz','allSixWithin1Pct','unsortedBeams','nonpositive'};
M = zeros(3,8);
for j = 1:3
    a = meta.split==split(j);
    M(j,:) = freqstudy.measure(P(a,:),ref(a,:));
end
rows = [repmat(key,3,1),table(split),array2table(M,'VariableNames',labels)];
end
