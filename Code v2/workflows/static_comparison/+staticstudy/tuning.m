% first argumnet is ignored, second is outputfolder, third config of models
function tuning(~,out,cfg)

    % Tune against validation only. Each attempt is an immutable checkpoint.
    % if model is already tuned tunig is skipped
    assert(~isfile(fullfile(out,'freeze_manifest.csv')),'study:AlreadyFrozen', ...
        'Tuning is forbidden after the freeze.');
    % timer for tuning    
    globalTimer=tic;
    % statring point as text
    globalStart=string(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
    % for cleanup later
    globalCleanup=onCleanup(@()staticstudy.recordSearch(out,"all",globalStart,globalTimer));
    % trainingdata and valdata
    train=surrogate.loadDataset(cfg.paths.training_file);
    val=staticstudy.reference(out,"tune","val");
    % checks if validation and training are compatible
    surrogate.validateTrainingSplits(train,val);
    
    subsets=surrogate.study.nestedTrainingSubsets(train.caseIds,staticstudy.trainingBlocks(train,cfg), ...
        cfg.training_sizes,  cfg.seeds_selection);
    data=staticstudy.subset(train,  subsets{find(cfg.training_sizes==cfg.tuning_size,1),1});
    methods=string(cfg.methods(:)');
    selections=struct;
    for method=methods
        candidates=staticstudy.candidates(method,cfg);
        scores=nan(numel(candidates),1);
        p95=scores;
        attempted=0;
        familyFolder=fullfile(out,'tuning',method);
        if ~isfolder(familyFolder)
            mkdir(familyFolder);
        end
        sessionsFile=fullfile(familyFolder,'search_sessions.csv');
        previous=0;
        if isfile(sessionsFile)
            old=readtable(sessionsFile,'TextType','string');
            previous=sum(old.elapsed_seconds);
        end
        timer=tic;
        startUtc=string(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
        searchCleanup=onCleanup(@()staticstudy.recordSearch(familyFolder,method,startUtc,timer));
        for k=1:numel(candidates)
            folder=fullfile(out,'tuning',method,sprintf('candidate_%03d_seed%d',k,cfg.seed_tuning));
            if ~isfile(fullfile(folder,'result.mat')) && previous+toc(timer)>=0.6*cfg.search_budget_seconds_per_family
                break;
            end
            result=staticstudy.fitCheckpoint(folder,method,data,val,candidates{k});
            attempted=attempted+1;
            if result.status=="ok"
                scores(k)=result.meanError;
                p95(k)=result.p95Error;
            end
        end
        valid=find(isfinite(scores));
        assert(~isempty(valid),'study:NoCandidate','No valid candidate for %s.',method);
        [~,order]=sortrows([scores(valid),p95(valid),valid],[1 2 3]);
        best=valid(order(1:min(2,numel(order))));
        confirmation=nan(numel(best),1);
        confirmationP95=confirmation;
        for n=1:numel(best)
            k=best(n);
            vals=[];
            tails=[];
            if method=="pod_gpr"
                vals=scores(k);
                tails=p95(k);
            else
                for seed=cfg.seeds_network(:)'
                    c=candidates{k};
                    c.seed=seed;
                    folder=fullfile(out,'tuning',method,sprintf('candidate_%03d_seed%d',k,seed));
                    if ~isfile(fullfile(folder, ...
                            'result.mat')) && previous+toc(timer)>=cfg.search_budget_seconds_per_family
                        break;
                    end
                    result=staticstudy.fitCheckpoint(folder,method,data,val,c);
                    if seed~=cfg.seed_tuning
                        attempted=attempted+1;
                    end
                    if result.status=="ok"
                        vals(end+1)=result.meanError; %#ok<AGROW>
                        tails(end+1)=result.p95Error; %#ok<AGROW>
                    end
                end
            end
            if method=="pod_gpr" || numel(vals)==numel(cfg.seeds_network)
                confirmation(n)=mean(vals);
                confirmationP95(n)=mean(tails);
            end
        end
        valid=find(isfinite(confirmation));
        assert(~isempty(valid),'study:ConfirmationIncomplete', ...
            'No candidate with all required confirmations for %s within budget.',  method);
        [~,order]=sortrows([confirmation(valid),confirmationP95(valid),best(valid)],[1 2 3]);
        winner=best(valid(order(1)));
        selections.(method)=candidates{winner};
        summary=table((1:numel(candidates))',scores,p95,'VariableNames',{'Candidate','MeanError','P95Error'});
        folder=fullfile(out,'tuning',method);
        writetable(summary,fullfile(folder,'candidate_summary.csv'));
        info=struct('attempted',attempted,'candidates',numel(candidates),'spentSeconds',previous+toc(timer), ...
            'winner',  winner,  'confirmedCandidates',  best,  'confirmation',  confirmation,  'confirmationP95',  confirmationP95);
        save(fullfile(folder,'search_summary.mat'),'info');
        clear searchCleanup
    end
    selectionFile=fullfile(out,'selections.mat');
    if isfile(selectionFile)
        old=load(selectionFile,'selections');
        assert(isequaln(old.selections,selections),'study:SelectionChanged','Selection changed on resume.');
    else
        save(selectionFile,'selections','-v7.3');
    end
    writelines(string(staticstudy.hash(selectionFile)),fullfile(out,'selections.sha256'));
    clear globalCleanup
end
