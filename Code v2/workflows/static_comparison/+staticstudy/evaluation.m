function evaluation(~,out,cfg,freezeManifest)
%evaluation Evaluate only the main, controlled POD and distribution fits.
    if nargin<4
        freezeManifest=staticstudy.checkFrozen(out);
    end
    refs.interpolation=staticstudy.loadReference(out,"interpolation");
    refs.extrapolation=staticstudy.loadReference(out,"extrapolation");

    paths=freezeManifest.Path(endsWith(freezeManifest.Path,filesep+"result.mat"));
    [parent,leaf]=fileparts(fileparts(paths));
    [~,branch]=fileparts(parent);
    main=ismember(branch,["runs","controlled"]) & startsWith(leaf,"n");
    distribution=branch=="distribution" & startsWith(leaf,["space_","skew_"]);
    paths=paths(main | distribution);
    assert(~isempty(paths),'study:NoModels','No trained models found.');

    % Preserve the randomized evaluation order without changing the caller's RNG.
    prior=rng;
    cleanup=onCleanup(@()rng(prior));
    rng(cfg.seed_evaluation,'twister');
    paths=paths(randperm(numel(paths)));
    for k=1:numel(paths)
        checkpoint=paths(k);
        a=load(checkpoint,'result');
        fit=a.result;
        folder=fileparts(checkpoint);
        modelFile=fullfile(folder,'model.mat');
        if fit.status=="ok"
            assert(ismember(modelFile,freezeManifest.Path),'study:FreezeInvalid','Model absent from freeze.');
        end
        relative=extractAfter(folder,strlength(string(out))+1);
        resultFolder=fullfile(out,'evaluation',relative);
        if ~isfolder(resultFolder)
            mkdir(resultFolder);
        end
        for role=["interpolation","extrapolation"]
            filename=fullfile(resultFolder,role+'.mat');
            hashFile=filename+'.sha256';
            if isfile(filename) && ~isfile(hashFile)
                movefile(filename,filename+'.incomplete');
            end
            if isfile(filename)
                assert(strcmp(staticstudy.hash(filename),strtrim(fileread(hashFile))), ...
                    'study:EvaluationChanged',  'Evaluation checkpoint changed.');
                continue
            end

            staticstudy.requireBudget(out,30);
            staticstudy.requireSpace(out);
            data=refs.(role);
            missing=nan(numel(data.caseIds),1);
            observed=struct('method',fit.method,'role',role,'status',fit.status,'message',fit.message, ...
                'fitSeconds',fit.fitSeconds,'report',fit.report,'trainingIds',fit.trainingIds, ...
                'config',fit.config,'caseIds',data.caseIds,'absolute',missing,'referenceNorm',missing, ...
                'relative',missing,'tipError',missing,'maxMagnitudeError',missing, ...
                'projectionSquared',missing,'regressionSquared',missing,'reconstructionSquared',missing, ...
                'decompositionResidual',missing,'decompositionValid',missing,'singleTimes',[],'batchTimes',[], ...
                'loadSeconds',NaN,'saveSeconds',fit.saveSeconds,'modelBytes',NaN, ...
                'femTip',missing,'eulerBernoulliTip',missing,'timoshenkoTip',missing);
            if fit.status=="ok"
                try
                    started=tic;
                    model=surrogate.loadModel(modelFile);
                    observed.loadSeconds=toc(started);

                    fileInfo=dir(modelFile);
                    observed.modelBytes=fileInfo.bytes;
                    [observed,request]=staticstudy.observeModel(model,data,observed,fit.method,cfg);
                    if role=="interpolation"
                        [observed.singleTimes,observed.batchTimes]=staticstudy.timePrediction(model,request,cfg);
                    end
                catch err
                    observed.status="failed";
                    observed.message=string(err.identifier)+": "+string(err.message);
                end
            end
            temporary=[tempname(resultFolder),'.mat'];
            save(temporary,'observed','-v7.3');
            [ok,msg]=movefile(temporary,filename);
            assert(ok,'study:EvaluationWrite','%s',msg);
            writelines(string(staticstudy.hash(filename)),hashFile);
        end
    end
    writelines("test evaluation completed",fullfile(out,'evaluation.complete'));
end
