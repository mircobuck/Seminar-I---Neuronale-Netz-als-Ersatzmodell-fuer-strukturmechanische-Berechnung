function [D,F,T]=data(out,name)
% A whole beam is the sampling unit. Geometry-only features are safe to cache.
if name=="test"
    assert(isfile(fullfile(out,'freeze.complete')),'frequency:TestLocked','Test labels are locked.')
end
f=fullfile(out,name+".mat");
assert(string(surrogate.study.hash(f))==strtrim(fileread(fullfile(out,name+".sha256"))), ...
    'frequency:Changed','Reference data changed.')
s=load(f,'T'); T=s.T;
D=freqstudy.features(T{:,4:11});
F=T{:,"solidHz"+(1:6)};
assert(isequal(D.mode,T{:,"mode1D"+(1:6)}) && max(abs(D.B./T{:,"beamHz"+(1:6)}-1),[],'all')<1e-10)
end
