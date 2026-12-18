function [D,F,T,folds] = trainingData(base)
%trainingData Verify original data, features and all paired training splits.
freqstudy.protocol(base,false)
[D,F,T] = freqstudy.data(base,"training");
assert(height(T)==768 && all(T.split=="train"))
folds = readtable(fullfile(base,"folds.csv"));
assert(isequal(folds,freqstudy.folds(T.group(T.geometry=="stepped"))))
for g = ["uniform","stepped"]
    assert(isequal(T.pair(T.geometry==g),(1:384)'))
end
end
