function runFrequencySweep(phase,workers,experiment)
%runFrequencySweep Compare PINN and DeepONet with five archived surrogates.
% Use runFrequencySweep("all",4,"frequency_sweep_repeat") for a new run.
arguments
    phase (1,1) string {mustBeMember(phase,["status","train","evaluate","confirm","report","all"])} = "status"
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
    experiment (1,1) string = "frequency_sweep_v1"
end
assert(~isempty(regexp(experiment,'^frequency_sweep_[A-Za-z0-9_]+$','once')), ...
    'freqsweep:Folder','Choose a name starting with frequency_sweep_.')
root = string(fileparts(mfilename('fullpath')));
base = fullfile(root,"experiments","frequency_v1");
out = fullfile(root,"experiments",experiment);
code = fullfile(root,"workflows","frequency_sweep");
old = path;
restore = onCleanup(@()path(old));
addpath(root,code,fullfile(root,'workflows','frequency_neural'), ...
    fullfile(root,'workflows','frequency'),fullfile(root,'workflows','stepped_beam'),'-begin')
if phase=="status"
    fprintf('%s\n',out)
    files = ["protocol.csv";"choices.csv";"freeze.csv";"predictions.csv";"confirmation.csv"; ...
        "VERFAHREN.md";"REPORT.md";"BESTAETIGUNG.md"];
    disp(table(files,isfile(fullfile(out,files)),'VariableNames',{'file','present'}))
    fprintf('%d / 68 bundles, %d validation blocks\n',numel(dir(fullfile(out,'models','*.mat'))), ...
        numel(dir(fullfile(out,'checkpoints','*','*.mat'))))
    return
end
if phase=="train" || phase=="all"
    if ~isfolder(out), mkdir(out), end
    if ~isfile(fullfile(out,'freeze.csv')), freqsweep.train(base,out,workers), end
    freqsweep.freeze(base,out,false)
end
if phase=="evaluate" || phase=="all"
    freqsweep.evaluate(base,out)
end
if phase=="confirm" || phase=="all"
    freqsweep.confirm(base,out,min(2,workers))
    freqsweep.worstCase(out);
end
if phase=="report" || phase=="all"
    freqsweep.freeze(base,out,true)
    python = string(getenv("FREQUENCY_PYTHON"));
    if python=="", python = "python"; end
    scripts = ["analysis_sweep.py","report.py"];
    if isfile(fullfile(out,"confirmation.csv"))
        for stem = ["confirmation","confirmation_predictions"]
            assert(string(surrogate.study.hash(fullfile(out,stem+".csv")))== ...
                strtrim(fileread(fullfile(out,stem+".sha256"))))
        end
        scripts(end+1) = "confirm.py";
    end
    for script = scripts
        status = system(sprintf('"%s" -B "%s" "%s"',python,fullfile(code,script),out),'-echo');
        assert(status==0,'freqsweep:Report','Python failed in %s.',script)
    end
end
end
