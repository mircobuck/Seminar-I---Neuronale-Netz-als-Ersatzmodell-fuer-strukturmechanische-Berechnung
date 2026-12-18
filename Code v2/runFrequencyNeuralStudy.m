function runFrequencyNeuralStudy(phase,workers,experiment)
%runFrequencyNeuralStudy Exploratory extension of the frozen frequency_v1 series.
% Run "all" for the study, "status" for a read-only summary. Use a new
% experiment name for changed settings. No existing reference is regenerated.
arguments
    phase (1,1) string {mustBeMember(phase,["status","train","evaluate","report","all"])} = "status"
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
    experiment (1,1) string = "frequency_neural_v1"
end
assert(~isempty(regexp(experiment,'^frequency_neural_[A-Za-z0-9_]+$','once')),'freqnet:Name','Invalid output name.')
root = fileparts(mfilename('fullpath'));
base = fullfile(root,"experiments","frequency_v1");
out = fullfile(root,"experiments",experiment);
code = fullfile(root,"workflows","frequency_neural");
old = path;
reset = onCleanup(@()path(old));
addpath(root,code,fullfile(root,'workflows','frequency'),fullfile(root,'workflows','stepped_beam'),'-begin')
if phase=="status"
    fprintf('%s\n',out)
    files = ["freeze.csv";"predictions.csv";"summary.csv";"REPORT.md"];
    disp(table(files,isfile(fullfile(out,files)),'VariableNames',{'file','present'}))
    return
end
if phase=="train" || phase=="all"
    if ~isfolder(out), mkdir(out), end
    if ~isfile(fullfile(out,'freeze.csv')), freqnet.train(base,out,workers), end
    freqnet.freeze(base,out,false)
    fprintf('Verified 34 frozen bundles.\n')
end
if phase=="evaluate" || phase=="all"
    freqnet.freeze(base,out,true)
    freqnet.evaluate(base,out)
end
if phase=="report" || phase=="all"
    freqnet.freeze(base,out,true)
    python = getenv("FREQUENCY_PYTHON");
    if isempty(python)
        exe = fullfile(getenv('LOCALAPPDATA'),'Programs','Python','Python312','python.exe');
        if isfile(exe), python = exe; else, python = 'python'; end
    end
    for script = ["analyze.py","report.py"]
        status = system(sprintf('"%s" -B "%s" --out "%s"',python,fullfile(code,script),out),'-echo');
        assert(status==0,'freqnet:Report','Python failed in %s.',script)
    end
end
end
