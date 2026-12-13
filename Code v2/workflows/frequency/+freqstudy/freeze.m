function freeze(out,checkOnly)
% Pin the fitted models, selected settings and test inputs before generating labels.
freqstudy.protocol(out,false);
J=freqstudy.jobs();
files=["design.mat";"training.mat";"protocol.csv";"choices.csv";"validation.csv";"costs.csv"; ...
    "parameters.csv";"models/"+J.id+".mat";"selection/"+J.id(J.tune)+".mat"];
C=readtable(fullfile(out,'costs.csv'),'TextType','string');
assert(isequal(J.id,C.id) && all(isfinite(C.cvMapePct(J.tune))) && all(isfinite(C.fitSeconds)))
file=fullfile(out,'freeze.csv');
sha=strings(size(files));
for k=1:numel(files)
    path=fullfile(out,files(k));
    sha(k)=surrogate.study.hash(path);
end
if checkOnly || isfile(file)
    frozen=readtable(file,'TextType','string');
    assert(isequal(frozen.files,files) && isequal(frozen.sha,sha),'frequency:InvalidFreeze','Freeze mismatch.')
else
    assert(~isfile(fullfile(out,'test.mat')) && ~isfolder(fullfile(out,'test_blocks')), ...
        'frequency:FreezeOrder','Cannot first freeze after the test was started.')
    flags=cell(height(J),1);
    for k=1:height(J)
        s=load(fullfile(out,'models',J.id(k)+".mat"),'r');
        expected=0;
        if J.stochastic(k), expected=42:44; end
        assert(isequal(s.r.seeds,expected) && numel(s.r.nets)==numel(expected) && s.r.candidate==C.candidate(k))
        f=nan(numel(expected),1);
        for j=1:numel(expected)
            model=s.r.nets{j};
            assert(model.method==J.method(k) && model.variant==J.variant(k) && model.seed==expected(j))
            if ~isempty(model.flag), f(j)=min(model.flag,[],'omitnan'); end
        end
        flags{k}=table(repmat(J.id(k),numel(expected),1),expected(:),f, ...
            'VariableNames',{'id','seed','minFlag'});
    end
    writetable(vertcat(flags{:}),fullfile(out,'fit_status.csv'))
    writetable(table(files,sha),file)
end
fprintf('Verified %d comparison cells and %d frozen files.\n',height(J),numel(files))
end
