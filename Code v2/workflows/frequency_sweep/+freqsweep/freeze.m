function freeze(base,out,verifyOnly)
%freeze Verify models and choices before test scores are available.
freqsweep.protocol(base,out,false)
C = readtable(fullfile(out,'choices.csv'),'TextType','string');
assert(height(C)==102 && numel(unique(C.id))==68 && all(isfinite(C.cvMapePct(C.method~="control"))))
names = ["protocol.csv";"choices.csv";"validation.csv";"fit_status.csv";"candidates.csv"; ...
    "models/"+unique(C.id)+".mat"];
sha = arrayfun(@(f) string(surrogate.study.hash(fullfile(out,f))),names);
manifest = table(names,sha,'VariableNames',{'file','sha256'});
file = fullfile(out,'freeze.csv');
if verifyOnly || isfile(file)
    % Repeated underscores in bundle names can fool delimiter inference.
    assert(isequal(manifest,readtable(file,'Delimiter',',','TextType','string')), ...
        'freqsweep:Changed','The frozen model set has changed.')
else
    assert(~isfile(fullfile(out,'predictions.csv')),'freqsweep:Order','Freeze before evaluation.')
    writetable(manifest,file)
    fprintf('Frozen: 68 bundles with 306 networks.\n')
end
end
