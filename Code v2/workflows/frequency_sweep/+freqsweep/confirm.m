function confirm(base,out,workers)
%confirm Make predictions on new pairs before generating any of their labels.
arguments
    base (1,1) string
    out (1,1) string
    workers (1,1) double {mustBeInteger,mustBeNonnegative}
end
freqsweep.freeze(base,out,true)
pairs = freqsweep.newPairs(base);
folder = fullfile(out,"reference_blocks");
if ~isfolder(folder), mkdir(folder), end
file = fullfile(out,"confirmation_predictions.csv");
stamp = fullfile(out,"confirmation_predictions.sha256");
if isfile(stamp)
    assert(string(surrogate.study.hash(file))==strtrim(fileread(stamp)))
    design = readtable(fullfile(out,"confirmation_design.csv"),'TextType','string');
    assert(isequal(design(:,1:3),pairs(:,1:3)) && max(abs(design{:,4:11}./pairs{:,4:11}-1),[],'all')<1e-12)
else
    assert(isempty(dir(fullfile(folder,"block_*.mat"))),'freqsweep:Order','Predictions must precede FEM.')
    [P,times] = freqsweep.forecast(base,out,pairs);
    writetable(pairs,fullfile(out,"confirmation_design.csv"))
    writetable(times,fullfile(out,"benchmark.csv"))
    writetable(P,file)
    writelines(string(surrogate.study.hash(file)),stamp)
end
if workers>0 && isempty(gcp("nocreate"))
    pool = parpool("Threads",workers);
    resetPool = onCleanup(@()delete(pool));
end
X = pairs{:,4:11};
F = zeros(height(pairs),8);
for j = 1:12:height(pairs)
    ids = j:j+11;
    file = fullfile(folder,sprintf('block_%03d.mat',ceil(j/12)));
    inputs = X(ids,:);
    if isfile(file)
        state = load(file);
        assert(isequal(inputs,state.inputs))
        block = state.block;
    else
        block = zeros(12,8);
        parfor (i = 1:12,workers)
            tick = tic;
            [f,info] = stepstudy.solid(inputs(i,:),3);
            block(i,:) = [f,toc(tick),info.residual];
        end
        save(file+".partial.mat",'inputs','block')
        movefile(file+".partial.mat",file)
    end
    F(ids,:) = block;
    fprintf('[%s] New FEM %d/768 | %.2f s median | residual %.2g\n', ...
        string(datetime('now')),ids(end),median(block(:,7)),max(block(:,8)))
end
assert(all(isfinite(F),'all') && all(F(:,1:6)>0,'all') && all(diff(F(:,1:6),1,2)>=0,'all') ...
    && all(F(:,8)<1e-6),'freqsweep:FEM','Invalid confirmation reference.')
ref = [pairs,array2table(F,'VariableNames',["solidHz"+(1:6),"seconds","residual"])];
file = fullfile(out,'confirmation.csv');
writetable(ref,file)
writelines(string(surrogate.study.hash(file)),fullfile(out,'confirmation.sha256'))
end
