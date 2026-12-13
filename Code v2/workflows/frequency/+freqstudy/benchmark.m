function benchmark(out)
% Serial timings after warm-up, no geometry or beam-frequency cache.
[~,F,T]=freqstudy.data(out,"test");
C=readtable(fullfile(out,'costs.csv'),'TextType','string');
C=C(C.nTrain==384,:);
folder=fullfile(out,'timings'); if ~isfolder(folder), mkdir(folder); end
old=maxNumCompThreads(1); reset=onCleanup(@()maxNumCompThreads(old));
results=cell(height(C),1);
for geom=["uniform","stepped"]
    cases=T.split=="main" & T.geometry==geom;
    X=T{cases,4:11}; f=F(cases,:);
    pos=round(linspace(1,384,12)); casesT=T(cases,:);
    pair=casesT.pair(pos(:));
    femfile=fullfile(folder,geom+"_fem.csv");
    if ~isfile(femfile)
        stepstudy.solid(X(1,:),3);
        elapsed=zeros(12,2);
        for k=1:12
            for j=1:2
                t=tic;
                reference=stepstudy.solid(X(pos(k),:),3);
                elapsed(k,j)=toc(t);
                assert(max(abs(reference./f(pos(k),:)-1))<1e-6)
            end
            fprintf('%s serial FEM %d/12\n',geom,k)
        end
        writetable(table(pair,elapsed(:,1),elapsed(:,2),'VariableNames',{'pair','run1','run2'}),femfile)
    end
    b=readtable(femfile);
    assert(isequal(b.pair,pair))
    fem=median(median(b{:,2:3},2));
    for k=find(C.geometry==geom)'
        checkpoint=fullfile(folder,C.id(k)+".mat");
        if ~isfile(checkpoint)
            path=fullfile(out,'models',C.id(k)+".mat");
            v=load(path,'r');
            net=v.r.nets{1};
            % Time one model, not the bundle containing three starts.
            one=fullfile(folder,'single.mat');
            save(one,'net')
            meta=dir(one);
            a=load(one,'net');
            assert(isequaln(a.net,net),'frequency:Load','Saved model did not round-trip.')
            tick=tic; a=load(one,'net'); readSeconds=toc(tick);
            net=a.net;
            q=freqstudy.query(net,X);
            assert(all(isfinite(q),'all'))
            single=zeros(12,30);
            for j=1:12
                x=X(pos(j),:);
                y=freqstudy.query(net,x);
                assert(max(abs(y-q(pos(j),:))./max(abs(y),1))<1e-6)
                for rep=1:30
                    tick=tic; freqstudy.query(net,x); single(j,rep)=toc(tick);
                end
            end
            batch=zeros(3,1);
            for rep=1:3
                tick=tic; freqstudy.query(net,X); batch(rep)=toc(tick);
            end
            fit=v.r.fitSeconds(1); pred=median(median(single,2));
            offline=fit+readSeconds+[0,C.searchSeconds(k),C.searchSeconds(k)+C.referenceSeconds(k)];
            breaks=inf(1,3);
            if fem>pred, breaks=ceil(offline/(fem-pred)); end
            r=C(k,{'geometry','method','variant','nTrain','selection','searchSeconds','referenceSeconds'});
            r.seed=v.r.seeds(1); r.fitSeconds=fit; r.loadSeconds=readSeconds;
            r.predictSeconds=pred; r.femSeconds=fem; r.batchSeconds=median(batch);
            r.modelBytes=meta.bytes; r.breakEvenFit=breaks(1); r.breakEvenSearch=breaks(2); r.breakEvenAll=breaks(3);
            save(checkpoint+".partial.mat",'r','pair','single','batch')
            movefile(checkpoint+".partial.mat",checkpoint)
        end
        data=load(checkpoint,'r'); results{k}=data.r;
    end
end
writetable(vertcat(results{:}),fullfile(out,'benchmark.csv'))
freqstudy.meshCheck(out,T);
end
