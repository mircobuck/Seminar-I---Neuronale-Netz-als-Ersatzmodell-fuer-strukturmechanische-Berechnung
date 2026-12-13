function [current,frozen] = verify(root,out,cfg,frozenPhase)
    %verify Verify source and input identity once at each phase boundary.
    file=fullfile(out,'source_manifest.csv');
    assert(isfile(file),'study:NotInitialized','Initialize this run before executing phases.');
    saved=readtable(file,'TextType','string','Delimiter',',','VariableNamingRule','preserve');
    frozen = [];
    if nargin>3 && frozenPhase
        frozen = staticstudy.checkFrozen(out);
    end
    current = staticstudy.sources(root,cfg,frozen);
    assert(isequal(saved,current),'study:SourceChanged', ...
        'Code, configuration or input data changed. Start a new run; do not rewrite the manifest.');
end
