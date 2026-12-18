function train(base,out,workers)
%train Resume a paired learning curve from completed CV blocks or models.
arguments
    base (1,1) string
    out (1,1) string
    workers (1,1) double {mustBeInteger,mustBeNonnegative}
end
freqsweep.protocol(base,out,true)
[D,F,T,folds] = freqsweep.trainingData(base);
if workers>0 && isempty(gcp("nocreate"))
    pool = parpool("Threads",workers);
    resetPool = onCleanup(@()delete(pool));
end
J = freqstudy.jobs();
J = J(J.method=="mlp" & J.variant=="modes",{'geometry','nTrain','selection'});
J = sortrows(J,{'nTrain','geometry','selection'},{'descend','ascend','ascend'});
J = [J;J];
J.method = repelem(["deeponet";"pinn"],height(J)/2);
J.variant = repmat("modes",height(J),1);
J = sortrows(J,{'nTrain','geometry','method'},{'descend','ascend','ascend'});
modelDir = fullfile(out,"models");
if ~isfolder(modelDir), mkdir(modelDir), end
choices = cell(height(J),1);
validation = choices;
candidates = choices;
fits = choices;
for j = 1:height(J)
    key = J(j,:);
    label = key.method+"_"+key.geometry+"_"+key.nTrain+"_"+key.selection;
    file = fullfile(modelDir,label+".mat");
    fprintf('[%s] %d/%d %s\n',string(datetime('now')),j,height(J),label)
    if ~isfile(file)
        folder = fullfile(out,"checkpoints",label);
        if ~isfolder(folder), mkdir(folder), end
        a = folds.nTrain==key.nTrain & folds.selection==key.selection;
        ix = find(T.geometry==key.geometry);
        ix = ix(folds.pair(a));
        assert(isequal(T.pair(ix),folds.pair(a)) && numel(unique(ix))==key.nTrain)
        data = struct('D',freqstudy.rows(D,ix),'F',F(ix,:),'fold',folds.fold(a));
        result = freqsweep.search(data,key,folder,workers);
        save(file+".partial.mat",'-struct','result')
        movefile(file+".partial.mat",file)
    end
    result = load(file);
    assert(isequal(result.choices(1,key.Properties.VariableNames),key))
    [choices{j},fits{j}] = logFits(result,label);
    validation{j} = result.validation;
    candidates{j} = result.candidates;
    disp(choices{j}(:,{'method','id','width','depth','activation','optimizer','cvMapePct'}))
    writetable(vertcat(choices{1:j}),fullfile(out,'progress.csv'))
end
C = vertcat(choices{:});
C.Properties.VariableNames{'id'} = 'candidate';
C.Properties.VariableNames{'bundle'} = 'id';
assert(height(C)==102 && nnz(C.method=="control")==34)
writetable(C,fullfile(out,'choices.csv'))
writetable(vertcat(validation{:}),fullfile(out,'validation.csv'))
writetable(vertcat(candidates{:}),fullfile(out,'candidates.csv'))
writetable(vertcat(fits{:}),fullfile(out,'fit_status.csv'))
end

function [C,L] = logFits(result,label)
C = result.choices;
C.bundle = repmat(label,height(C),1);
C.fitSeconds = zeros(height(C),1);
rows = cell(height(C),1);
for i = 1:height(C)
    nets = [result.models{i,:}];
    assert(isequal([nets.seed],42:44) && all([nets.flag]>=0))
    C.fitSeconds(i) = mean([nets.seconds]);
    a = [nets.seed;nets.seconds;nets.flag;nets.iterations;nets.calls;nets.loss]';
    rows{i} = [repmat(C(i,1:6),3,1),array2table(a,'VariableNames', ...
        {'seed','seconds','flag','iterations','calls','loss'})];
end
L = vertcat(rows{:});
L.Properties.VariableNames{'id'} = 'candidate';
end
