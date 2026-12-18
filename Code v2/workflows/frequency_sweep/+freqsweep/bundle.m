function [nets,predict] = bundle(base,out,geometry,method)
%bundle Retrieve the selected N=384 models, checking the recorded file hash.
arguments
    base (1,1) string
    out (1,1) string
    geometry (1,1) string {mustBeMember(geometry,["uniform","stepped"])}
    method (1,1) string {mustBeMember(method, ...
        ["mlp","pod_mlp","gpr","pod_gpr","rbf","deeponet","pinn","control"])}
end
if ismember(method,["deeponet","pinn","control"])
    C = readtable(fullfile(out,"choices.csv"),'TextType','string');
    id = C.id(C.nTrain==384 & C.geometry==geometry & C.method==method);
    manifest = readtable(fullfile(out,"freeze.csv"),'Delimiter',',','TextType','string');
    file = "models/"+id+".mat";
    assert(isscalar(file) && string(surrogate.study.hash(fullfile(out,file)))== ...
        manifest.sha256(manifest.file==file),'freqsweep:Bundle','Invalid sweep model.')
    model = load(fullfile(out,file),'models','choices');
    nets = model.models(model.choices.method==method,:);
    predict = @freqsweep.predict;
else
    manifest = readtable(fullfile(base,"freeze.csv"),'Delimiter',',','TextType','string');
    file = "models/"+geometry+"_384_1_"+method+"_modes.mat";
    assert(string(surrogate.study.hash(fullfile(base,file)))== ...
        manifest.sha(manifest.files==file),'freqsweep:Archive','Invalid archived model.')
    model = load(fullfile(base,file),"r");
    nets = model.r.nets;
    predict = @freqstudy.predict;
end
end
