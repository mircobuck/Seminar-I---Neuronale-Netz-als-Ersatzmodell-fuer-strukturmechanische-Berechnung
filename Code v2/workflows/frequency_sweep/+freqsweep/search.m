function result = search(data,key,folder,workers)
%search Screen, refine and confirm on exactly the original training folds.
arguments
    data (1,1) struct
    key (1,:) table
    folder (1,1) string
    workers (1,1) double
end
C = freqsweep.design(key.method,key.geometry);
if key.nTrain==384
    initial = stage(data,C,42,600,workers,folder,"grid");
    leaders = freqsweep.order(C,initial);
    extra = freqsweep.refine(C,leaders);
    more = stage(data,extra,42,600,workers,folder,"refine");
    C = [C;extra];
    fast = freqsweep.order(C,[initial;more]);
    ids = freqsweep.finalists(fast);
    disp(fast(1:5,:))
    panel = C(ids,:);
    budget = 2500;
    screening = [initial;more];
else
    % Fixed before any 384-case selection. Never import its choice here.
    panel = C([1 25 26 27 28 31 43],:);
    short = C(1,:);
    short.width = 12;
    short.id = 115;
    panel = [panel;short];
    C = panel;
    budget = 600;
    screening = [];
end
confirm = stage(data,panel,42:44,budget,workers,folder,"confirm");
ranking = freqsweep.order(panel,confirm);
winner = ranking(1,:);
config = table2struct(winner(:,C.Properties.VariableNames));
runs = [screening;confirm];
result.validation = [repmat(key,height(runs),1),runs];
result.candidates = [repmat(key,height(C),1),C];
result.choices = [key,winner];
result.choices.budget = budget;
result.choices.searchSeconds = sum(runs.seconds);
n = 1+(key.method=="pinn");
models = cell(n,3);
for m = 1:n
    if m==2
        config.beta = 0;
        control = result.choices(1,:);
        control.method = "control";
        control.beta = 0;
        control{1,{'cvMapePct','cvP95Pct','cvLambdaPct','meanSeconds'}} = NaN;
        control.searchSeconds = 0;
        result.choices = [result.choices;control];
    end
    nets = cell(1,3);
    parfor (k = 1:3,workers)
        nets{k} = freqsweep.fit(data.D,data.F,config,k+41,budget);
    end
    models(m,:) = nets;
end
result.models = models;
end

function runs = stage(data,panel,seeds,budget,workers,folder,label)
% Write one bounded-size checkpoint at a time, never resume an incomplete file.
batch = 6;
if budget>600, batch = 1; end
starts = 1:batch:height(panel);
parts = cell(numel(starts),1);
for b = 1:numel(starts)
    file = fullfile(folder,label+"_"+b+".mat");
    subset = panel(starts(b):min(starts(b)+batch-1,height(panel)),:);
    if isfile(file)
        state = load(file);
        assert(isequal(state.subset,subset) && isequal(state.seeds,seeds) && state.budget==budget)
        parts{b} = state.rows;
    else
        rows = freqsweep.crossval(data,subset,seeds,budget,workers);
        save(file+".partial.mat",'rows','subset','seeds','budget')
        movefile(file+".partial.mat",file)
        parts{b} = rows;
        fprintf('[%s] %s %d/%d, %d fits, %.1f s summed\n', ...
            string(datetime('now')),label,b,numel(starts),height(rows),sum(rows.seconds))
    end
end
runs = vertcat(parts{:});
end
