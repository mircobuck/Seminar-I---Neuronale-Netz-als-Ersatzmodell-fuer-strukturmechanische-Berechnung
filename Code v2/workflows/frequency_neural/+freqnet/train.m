function train(base,out,workers)
%train Resume only when all training inputs and fitting code still match.
freqstudy.protocol(base,false)
[D,F,T] = freqstudy.data(base,"training");
folds = readtable(fullfile(base,'folds.csv'));
assert(isequal(folds,freqstudy.folds(T.group(T.geometry=="stepped"))))
assert(all(T.split=="train") && height(T)==768)
protocol(base,out)
folder = fullfile(out,"models");
if ~isfolder(folder), mkdir(folder), end
J = freqstudy.jobs();
J = J(J.method=="mlp" & J.variant=="modes",{'geometry','nTrain','selection'});
id = J.geometry+"_"+compose("%03d",J.nTrain)+"_"+J.selection;
files = fullfile(folder,id+".mat");
pending = find(~isfile(files));
if ~isempty(pending) && workers>0 && isempty(gcp("nocreate"))
    pool = parpool("Threads",workers);
    resetPool = onCleanup(@()delete(pool));
end
% Save a complete selection at a time. A partial write cannot count as a fit.
for first = 1:max(workers,1):numel(pending)
    batch = pending(first:min(first+max(1,workers)-1,end));
    tasks = cell(size(batch));
    for i = 1:numel(batch)
        j = batch(i);
        ff = folds(folds.nTrain==J.nTrain(j) & folds.selection==J.selection(j),:);
        ix = find(T.geometry==J.geometry(j));
        ix = ix(ff.pair);
        assert(isequal(T.pair(ix),ff.pair) && numel(unique(ix))==J.nTrain(j))
        args = {freqstudy.rows(D,ix),F(ix,:),ff.fold};
        if workers>0
            tasks{i} = parfeval(gcp("nocreate"),@freqnet.trainSet,1,args{:});
        else
            tasks{i} = freqnet.trainSet(args{:});
        end
    end
    for i = 1:numel(batch)
        j = batch(i);
        records = tasks{i};
        if workers>0, records = fetchOutputs(records); end
        save(files(j)+".partial.mat",'records')
        movefile(files(j)+".partial.mat",files(j))
        fprintf('[%s] %d/%d %s complete\n',string(datetime('now')),j,height(J),id(j))
    end
end
writeLogs(out,files,J,id)
end

function protocol(base,out)
names = ["fit","inputs","operator","operatorLoss","pinnLoss","predict","trainSet","train"]'+".m";
paths = [fullfile(base,"protocol.csv");fullfile(fileparts(mfilename('fullpath')),names)];
sha = arrayfun(@(f) string(surrogate.study.hash(f)),paths);
manifest = table(["frequency_v1/protocol.csv";names],sha,'VariableNames',{'file','sha256'});
file = fullfile(out,'protocol.csv');
if isfile(file)
    assert(isequal(manifest,readtable(file,'TextType','string')),'freqnet:Changed','Use a fresh output directory.')
else
    assert(~isfolder(fullfile(out,"models")),'freqnet:Untracked','Untracked models found.')
    writetable(manifest,file)
end
end

function writeLogs(out,files,J,id)
rows = cell(3*height(J),1);
logs = rows;
fits = rows;
for j = 1:height(J)
    saved = load(files(j),'records');
    for m = 1:3
        r = saved.records{m};
        assert(isequal(r.seeds,42:44) && numel(r.nets)==3)
        key = J(j,:);
        key.method = r.method;
        key.variant = "modes";
        i = 3*(j-1)+m;
        details = array2table(r.validation,'VariableNames', ...
            {'candidate','seed','fold','mapePct','p95Pct','seconds','flag','iterations'});
        logs{i} = [repmat(key,height(details),1),details];
        key.candidate = r.candidate;
        key.id = id(j);
        key.width = r.width;
        key.beta = r.nets{1}.beta;
        key.cvMapePct = r.cvMapePct;
        key.cvP95Pct = r.cvP95Pct;
        key.searchSeconds = r.searchSeconds;
        key.fitSeconds = mean(r.fitSeconds);
        rows{i} = key;
        nets = [r.nets{:}];
        fits{i} = [repmat(key(:,1:6),3,1),array2table([r.seeds',r.fitSeconds',[nets.flag]', ...
            [nets.iterations]',[nets.loss]'],'VariableNames',{'seed','seconds','flag','iterations','loss'})];
    end
end
writetable(vertcat(rows{:}),fullfile(out,'choices.csv'))
writetable(vertcat(logs{:}),fullfile(out,'validation.csv'))
writetable(vertcat(fits{:}),fullfile(out,'fit_status.csv'))
end
