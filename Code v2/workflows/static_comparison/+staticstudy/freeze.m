function freeze(root,out,cfg)
%freeze Verify fit checkpoints and bind them to the current source and inputs.
    source = staticstudy.verify(root,out,cfg);
    assert(isfile(fullfile(out,'training.complete')),'study:IncompleteTraining','Train before freezing.');
    staticstudy.validateReferences(out,cfg);
    file = fullfile(out,'freeze_manifest.csv');
    if isfile(file)
        staticstudy.checkFrozen(out);
        return
    end

    files = dir(fullfile(out,'**','*'));
    files = files(~[files.isdir]);
    paths = string(fullfile({files.folder},{files.name}))';
    [~,~,ext] = fileparts(paths);
    paths = paths(ismember(ext,[".mat",".csv",".json",".sha256",".complete"]));
    paths = setdiff(paths,source.Path);
    hashes = strings(size(paths));
    for k=1:numel(paths)
        hashes(k) = staticstudy.hash(paths(k));
    end
    manifest = sortrows([source; table(paths,hashes,'VariableNames',{'Path','SHA256'})],'Path');

    % Compare the exact hashes being frozen with the seals created at fit time.
    records = find(endsWith(manifest.Path,filesep+"result.mat") & ismember(manifest.Path,paths));
    assert(~isempty(records),'study:NoModels','Cannot freeze an empty training run.');
    for k=records(:)'
        resultFile = manifest.Path(k);
        folder = fileparts(resultFile);
        seal = strtrim(fileread(fullfile(folder,'result.sha256')));
        assert(strcmp(manifest.SHA256(k),seal),'study:CheckpointChanged','Fit checkpoint changed.');
        a = load(resultFile,'result');
        if a.result.status=="ok"
            model = manifest.Path==fullfile(folder,'model.mat');
            assert(any(model) && strcmp(manifest.SHA256(model),a.result.modelHash), ...
                'study:CheckpointChanged','Model checkpoint changed.');
        end
    end
    writetable(manifest,file);
    writelines(string(staticstudy.hash(file)),fullfile(out,'freeze_manifest.sha256'));
    staticstudy.checkFrozen(out);
end
