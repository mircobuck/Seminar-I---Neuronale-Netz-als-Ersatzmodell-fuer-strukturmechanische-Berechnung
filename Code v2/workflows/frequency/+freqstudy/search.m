function search(out,workers,isFit)
% The parent alone writes checkpoints. Thread workers see only the training subset.
assert(~isfile(fullfile(out,'freeze.complete')),'frequency:Frozen','Study is frozen.')
freqstudy.protocol(out,~isFit)
[D,F,T]=freqstudy.data(out,"training");
J=freqstudy.jobs();
folds=readtable(fullfile(out,'folds.csv'));
assert(isequal(folds,freqstudy.folds(T.group(T.geometry=="stepped"))))
selectDir=fullfile(out,'selection');
if isFit
    dst=fullfile(out,'models');
    choices=readtable(fullfile(out,'choices.csv'),'TextType','string');
    assert(isequal(J.id,choices.id)); pick=choices.candidate;
else
    dst=selectDir;
    J=J(J.tune,:); pick=zeros(height(J),1);
end
if ~isfolder(dst), mkdir(dst); end
paths=fullfile(dst,J.id+".mat");
pending=find(~isfile(paths));
fprintf('Pending %d / %d jobs in %s\n',numel(pending),height(J),dst)
w=max(1,workers);
busy=zeros(w,1); q={}; next=1;
while next<=numel(pending) || any(busy)
    while next<=numel(pending) && any(~busy)
        j=pending(next); next=next+1;
        ff=folds(folds.nTrain==J.nTrain(j) & folds.selection==J.selection(j),:);
        idx=find(T.geometry==J.geometry(j));
        ix=idx(ff.pair);
        assert(isequal(T.pair(ix),ff.pair) && all(T.split(ix)=="train"))
        args={freqstudy.rows(D,ix),F(ix,:),ff.fold,J.method(j),J.variant(j),isFit,pick(j)};
        slot=find(~busy,1);
        busy(slot)=j;
        if workers
            q{slot}=parfeval(gcp('nocreate'),@freqstudy.oneJob,1,args{:}); %#ok<AGROW>
        else
            r=freqstudy.oneJob(args{:});
        end
    end
    if workers
        active=find(busy);
        [whichOne,r]=fetchNext([q{active}]);
        slot=active(whichOne);
    end
    j=busy(slot); busy(slot)=0;
    if ~isfinite(r.candidate)
        save(paths(j)+".failed.mat",'r')
        error('frequency:NoCandidate','%s failed: %s',J.id(j),r.failures(1))
    end
    save(paths(j)+".partial.mat",'r')
    movefile(paths(j)+".partial.mat",paths(j))
    completed=height(J)-numel(pending)+next-1-nnz(busy);
    fprintf('[%s] %d/%d %s candidate %d\n',string(datetime('now')),completed,height(J),J.id(j),r.candidate)
end
if ~isFit
    summarize(out,selectDir,T,folds)
else
    times=zeros(height(J),1);
    for j=1:height(J)
        s=load(paths(j),'r'); times(j)=mean(s.r.fitSeconds);
        assert(s.r.candidate==pick(j))
    end
    choices.fitSeconds=times;
    writetable(choices,fullfile(out,'costs.csv'))
end
end

function summarize(out,folder,T,folds)
J=freqstudy.jobs();
key={'geometry','nTrain','selection','method','variant'};
C=J(:,[key,{'id'}]); C.candidate=ones(height(J),1);
C.cvMapePct=nan(height(J),1); C.cvP95Pct=C.cvMapePct;
C.searchSeconds=zeros(height(J),1); C.referenceSeconds=C.searchSeconds;
log=cell(height(J),1);
for j=1:height(J)
    a=folds.pair(folds.nTrain==J.nTrain(j) & folds.selection==J.selection(j));
    C.referenceSeconds(j)=sum(T.seconds(T.geometry==J.geometry(j) & ismember(T.pair,a)));
    if J.method(j)=="beam", C.referenceSeconds(j)=0; end
    if ~J.tune(j), continue; end
    v=load(fullfile(folder,J.id(j)+".mat"),'r'); r=v.r;
    C.candidate(j)=r.candidate; C.searchSeconds(j)=r.searchSeconds;
    C.cvMapePct(j)=r.cvMapePct; C.cvP95Pct(j)=r.cvP95Pct;
    scores=array2table(r.records,'VariableNames',{'candidate','seed','fold','mapePct','p95Pct','seconds','minFlag'});
    scores.status=repmat("ok",height(scores),1);
    scores.status(r.failures~="")="failed";
    scores.message=replace(r.failures,newline," ");
    log{j}=[repmat(J(j,key),height(scores),1),scores];
end
writetable(vertcat(log{J.tune}),fullfile(out,'validation.csv'))
writetable(C,fullfile(out,'choices.csv'))
end
