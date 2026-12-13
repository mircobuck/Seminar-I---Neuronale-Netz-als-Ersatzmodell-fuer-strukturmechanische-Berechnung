function pilot(out)
% Training-only timing and end-to-end trials. No use of validation winners.
[D,F,train]=freqstudy.data(out,"training");
J=freqstudy.jobs();
params=cell(0,3);
for m=unique(J.method,'stable')'
    c=freqstudy.candidates(m);
    for a=c
        params(end+1,:)={m,a.index,string(jsonencode(a))}; %#ok<AGROW>
    end
end
writetable(cell2table(params,'VariableNames',{'method','candidate','description'}),fullfile(out,'parameters.csv'))
rows=cell(0,7);
for n=[24 288]
    ids=find(train.geometry=="stepped",n);
    X=freqstudy.rows(D,ids);
    q=freqstudy.rows(D,find(train.geometry=="stepped",8,'last'));
    for m=["mlp","pod_mlp","rbf","gpr","pod_gpr","shared","experts"]
        c=freqstudy.candidates(m);
        t=tic;
        w=freqstudy.fit(X,F(ids,:),m,"modes",c(end),42);
        seconds=toc(t);
        p=freqstudy.predict(w,q);
        assert(isequal(size(p),[8 6]) && all(isfinite(p),'all'))
        mem=whos('w');
        rows(end+1,:)={n,m,c(end).index,seconds,mem.bytes,min(p,[],'all'),max(p,[],'all')}; %#ok<AGROW>
        fprintf('Pilot N=%d %s %.3f s, %d model bytes\n',n,m,seconds,mem.bytes)
    end
end
P=cell2table(rows,'VariableNames',{'nTrain','method','candidate','fitSeconds','modelBytes','minHz','maxHz'});
writetable(P,fullfile(out,'pilot.csv'))
if ispc
    [mem,sys]=memory;
    writelines(compose("MATLAB bytes %.0f, available physical bytes %.0f", ...
        mem.MemUsedMATLAB,sys.PhysicalMemory.Available),fullfile(out,'pilot_memory.txt'))
end
end
