function runFrequencyStudy(phase,workers)
%runFrequencyStudy Paired cantilever frequency comparison, from Code v2.
% "all" resumes the fixed experiment. "status" never starts calculations.
arguments
    phase (1,1) string = "status"
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
end
root=fileparts(mfilename('fullpath'));
out=fullfile(root,'experiments','frequency_v1');
old=path; resetPath=onCleanup(@()path(old));
addpath(root,fullfile(root,'workflows','frequency'),fullfile(root,'workflows','stepped_beam'),'-begin')
phases=["init","generateTraining","pilot","tune","train","freeze","generateTest","evaluate","benchmark","report"];
if phase=="status"
    disp(out)
    completed=isfile(fullfile(out,phases'+".complete"));
    disp(table(phases',completed,'VariableNames',{'phase','completed'}))
    % Count only final files. A partial checkpoint never completes a job.
    jobs=freqstudy.jobs();
    for folder=["selection","models"]
        ids=jobs.id;
        if folder=="selection", ids=ids(jobs.tune); end
        n=nnz(isfile(fullfile(out,folder,ids+".mat")));
        fprintf('%s %d/%d\n',folder,n,numel(ids))
    end
    for name=["training","test"]
        n=32;
        if name=="test", n=80; end
        blocks=compose("block_%03d.mat",1:n);
        done=nnz(isfile(fullfile(out,name+"_blocks",blocks)));
        fprintf('%s FEM %d/%d\n',name,12*done,12*n)
    end
    return
end
assert(phase=="all" || ismember(phase,phases),'frequency:Phase','Unknown phase %s.',phase)
if ~isfolder(out), mkdir(out); end
if workers>0 && isempty(gcp('nocreate'))
    pool=parpool("Threads",workers);
    resetPool=onCleanup(@()delete(pool));
end
for j=1:numel(phases)
    name=phases(j);
    if phase~="all" && phase~=name, continue; end
    marker=fullfile(out,name+".complete");
    if isfile(marker) && name~="report", continue; end
    assert(j==1 || isfile(fullfile(out,phases(j-1)+".complete")), ...
        'frequency:PhaseOrder','Missing previous phase before %s.',name);
    fprintf('\n[%s] %s\n',string(datetime('now')),name);
    switch name
        case "init"
            freqstudy.initialize(root,out);
        case "generateTraining"
            freqstudy.generate(out,false,workers);
        case "pilot"
            freqstudy.pilot(out);
        case "tune"
            freqstudy.search(out,workers,false);
        case "train"
            freqstudy.search(out,workers,true);
        case "freeze"
            freqstudy.freeze(out,false);
        case "generateTest"
            freqstudy.freeze(out,true);
            freqstudy.generate(out,true,workers);
        case "evaluate"
            freqstudy.freeze(out,true);
            freqstudy.evaluate(out);
        case "benchmark"
            freqstudy.freeze(out,true);
            freqstudy.benchmark(out);
        case "report"
            freqstudy.report(root,out);
    end
    writelines(string(datetime('now')),marker);
end
end
