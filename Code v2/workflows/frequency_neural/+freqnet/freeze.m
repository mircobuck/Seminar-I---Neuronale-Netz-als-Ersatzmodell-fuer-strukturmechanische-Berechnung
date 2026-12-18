function freeze(base,out,checkOnly)
%freeze Verify sources and frozen model files before any test read.
freqstudy.protocol(base,false)
p = readtable(fullfile(out,'protocol.csv'),'TextType','string');
paths = [fullfile(base,'protocol.csv');fullfile(fileparts(mfilename('fullpath')),p.file(2:end))];
assert(isequal(p.sha256,arrayfun(@(f) string(surrogate.study.hash(f)),paths)),'freqnet:Changed','Changed fit code.')
C = readtable(fullfile(out,'choices.csv'),'TextType','string');
assert(height(C)==102 && numel(unique(C.id))==34 && all(isfinite(C.cvMapePct)))
names = ["protocol.csv";"choices.csv";"validation.csv";"fit_status.csv";"models/"+unique(C.id)+".mat"];
sha = arrayfun(@(f) string(surrogate.study.hash(fullfile(out,f))),names);
manifest = table(names,sha,'VariableNames',{'file','sha256'});
file = fullfile(out,'freeze.csv');
if checkOnly || isfile(file)
    assert(isequal(manifest,readtable(file,'TextType','string')),'freqnet:Changed','Freeze mismatch.')
else
    assert(~isfile(fullfile(out,'predictions.csv')),'freqnet:Order','Freeze before evaluation.')
    writetable(manifest,file)
end
end
