function tuning(~,out,cfg)
%tuning Use the common validation search with the first balanced training subset.
    assert(~isfile(fullfile(out,'freeze_manifest.csv')),'study:AlreadyFrozen', ...
        'Tuning is forbidden after the freeze.');
    timer = tic;
    started = string(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
    cleanup = onCleanup(@()staticstudy.recordSearch(out,"all",started,timer));

    [train,val,subsets] = staticstudy.validateReferences(out,cfg);
    data = staticstudy.subset(train,subsets{cfg.training_sizes==cfg.tuning_size,1});
    surrogate.study.selectConfigurations(out,cfg,data,val);
end
