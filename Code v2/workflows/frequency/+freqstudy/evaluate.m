function evaluate(out)
[D,F,T]=freqstudy.data(out,"test");
C=readtable(fullfile(out,'costs.csv'),'TextType','string');
cols={'geometry','nTrain','selection','method','variant','candidate'};
metrics={'mapePct','medianPct','p95Pct','maxPct','maeHz','allSixWithin1Pct','unsortedBeams','nonpositive'};
temp=fullfile(out,'predictions.partial.csv');
stats=cell(3*height(C),1); i=0;
for geom=["uniform","stepped"]
    ix=T.geometry==geom; Q=freqstudy.rows(D,ix);
    data=T(ix,{'pair','split','group'}); ref=F(ix,:);
    for j=find(C.geometry==geom)'
        w=load(fullfile(out,'models',C.id(j)+".mat"),'r');
        for z=1:numel(w.r.seeds)
            y=freqstudy.predict(w.r.nets{z},Q);
            key=C(j,cols); key.seed=w.r.seeds(z);
            t=[repmat(key,height(data),1),data,array2table(y,'VariableNames',"predHz"+(1:6))];
            if i==0, writetable(t,temp); else, writetable(t,temp,'WriteMode','append','WriteVariableNames',false); end
            split=["main";"gap";"extra"];
            M=zeros(3,8);
            for k=1:3
                a=data.split==split(k);
                M(k,:)=freqstudy.measure(y(a,:),ref(a,:));
            end
            i=i+1;
            stats{i}=[repmat(key,3,1),table(split),array2table(M,'VariableNames',metrics)];
        end
    end
    fprintf('Evaluated %s with all stored seeds.\n',geom)
end
assert(i==1530)
movefile(temp,fullfile(out,'predictions.csv'),'f')
writetable(vertcat(stats{1:i}),fullfile(out,'summary_matlab.csv'))
end
