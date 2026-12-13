function protocol(out,create)
% Pin all inputs used for fitting. A stale search cannot silently enter the freeze.
package=fileparts(mfilename('fullpath'));
step=fullfile(fileparts(fileparts(package)),'stepped_beam','+stepstudy');
files=[fullfile(out,["training.mat","folds.csv","design.mat"]), ...
    fullfile(package,["jobs","folds","candidates","features","modeRows","fit","predict","measure", ...
    "tanhFit","gpFit","gpKernel","gpPredict","regressionInputs","rows","data","select","oneJob","search"]+".m"), ...
    fullfile(step,["fitStandardizedMlp","beam","solid","curveSplits"]+".m"), ...
    string(which('surrogate.models.shared.rbfFeatures'))];
sha=strings(numel(files),1);
for i=1:numel(files), sha(i)=surrogate.study.hash(files(i)); end
file=fullfile(out,'protocol.csv');
if create && ~isfile(file)
    [~,names,extensions]=fileparts(files(:));
    writetable(table(names+extensions,sha,'VariableNames',{'file','sha256'}),file)
else
    old=readtable(file,'TextType','string');
    assert(isequal(old.sha256,sha),'frequency:ProtocolChanged', ...
        'Training code, folds or data changed. Use a new experiment directory.')
end
end
