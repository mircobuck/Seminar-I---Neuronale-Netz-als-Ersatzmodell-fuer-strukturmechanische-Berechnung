function protocol(base,out,create)
%protocol Bind all optimization inputs to this experiment before training.
freqstudy.protocol(base,false)
here = fileparts(mfilename('fullpath'));
workflows = fileparts(fileparts(here));
src = ["activate","crossval","deeponet","design","finalists","fit","inputs", ...
    "order","pinn","predict","protocol","refine","search","train","trainingData"]'+".m";
plans = ["pinn_stepped";"deeponet_uniform";"deeponet_stepped"]+".csv";
files = [fullfile(base,"protocol.csv");fullfile(here,src); ...
    fullfile(workflows,"frequency_tuning","plans",plans); ...
    fullfile(workflows,"frequency_neural","+freqnet","inputs.m")];
sha = arrayfun(@(f) string(surrogate.study.hash(f)),files);
names = ["frequency_v1/protocol.csv";src;plans;"freqnet/inputs.m"];
manifest = table(names,sha,'VariableNames',{'file','sha256'});
file = fullfile(out,"protocol.csv");
if create && ~isfile(file)
    assert(~isfolder(fullfile(out,"checkpoints")) && ~isfile(fullfile(out,"freeze.csv")))
    writetable(manifest,file)
else
    assert(isequal(manifest,readtable(file,'TextType','string')), ...
        'freqsweep:Protocol','Training inputs changed. Choose a new experiment name.')
end
end
