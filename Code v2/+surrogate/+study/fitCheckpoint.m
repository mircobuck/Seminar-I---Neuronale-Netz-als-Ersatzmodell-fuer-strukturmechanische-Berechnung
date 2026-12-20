function result=fitCheckpoint(folder,method,training,validation,config)
    % One immutable fit, with failure and validation metrics persisted.
    method=string(method);
    outputFile=fullfile(folder,'result.mat');
    modelFile=fullfile(folder,'model.mat');
    if isfile(outputFile)
        seal=fullfile(folder,'result.sha256');
        assert(isfile(seal) && strcmp(surrogate.study.hash(outputFile),strtrim(fileread(seal))), ...
            'study:CheckpointChanged',  'Checkpoint checksum mismatch.');
        a=load(outputFile,'result');
        result=a.result;
        assert(result.method==method && isequaln(result.config,config) &&  isequal(result.trainingIds, ...
            training.caseIds) && isequal(result.validationIds,validation.caseIds) &&  strcmp(result.trainingFingerprint,surrogate.models.shared.podFingerprint(training)) &&  strcmp(result.validationFingerprint,surrogate.models.shared.podFingerprint(validation)),  'study:CheckpointChanged',  'Existing checkpoint mismatches requested fit.');
        if result.status=="ok"
            if method=="rbf"
                assert(isfield(result.report,'centerSelection') && result.report.centerSelection=="kmeans", ...
                    'study:CheckpointChanged','This RBF checkpoint predates k-means. Use a new fit folder.');
            end
            assert(isfile(modelFile) && strcmp(surrogate.study.hash(modelFile),result.modelHash), ...
                'study:CheckpointChanged',  'Saved model changed or disappeared.');
        end
        return
    end
    assert(~isfolder(folder),'study:CheckpointIncomplete','Incomplete checkpoint exists: %s',folder);
    rootFolder=folder;
    while ~isfile(fullfile(rootFolder,'environment.mat'))
        parentFolder=fileparts(rootFolder);
        assert(~strcmp(parentFolder,rootFolder),'study:Environment','Study environment missing.');
        rootFolder=parentFolder;
    end
    estimate=120;
    if method=="pod_gpr"
        estimate=20+15*config.rank*(numel(training.caseIds)/384)^2;
    end
    surrogate.study.requireBudget(rootFolder,estimate);
    surrogate.study.requireSpace(rootFolder);
    parent=fileparts(folder);
    if ~isfolder(parent)
        mkdir(parent);
    end
    stage=tempname(parent);
    mkdir(stage);
    started=tic;
    fitSeconds=NaN;
    report=struct;
    result=struct('method',method,'config',config,'trainingIds',training.caseIds,  'validationIds', ...
        validation.caseIds,  'trainingFingerprint',  surrogate.models.shared.podFingerprint(training),  'validationFingerprint',  surrogate.models.shared.podFingerprint(validation),  'status',  "failed",  'errorId',  "",  'message',  "",  'fitSeconds',  NaN,  'saveSeconds',  NaN,  'wallSeconds',  NaN,  'meanError',  NaN,  'medianError',  NaN,  'p95Error',  NaN,  'maxError',  NaN,  'undefinedCount',  NaN,  'modelHash',  "",  'report',  report,  'caseErrors',  []);
    try
        fitStarted=tic;
        [model,report]=surrogate.fitModel(method,training,config);
        fitSeconds=toc(fitStarted);
        request=struct('inputParameters',validation.inputParameters,'parameterNames',validation.parameterNames, ...
            'parameterUnits',  validation.parameterUnits,  'caseIds',  validation.caseIds);
        prediction=surrogate.predictModel(model,request);
        metric=surrogate.evaluatePrediction(prediction,validation,  struct('staticReferenceFloor',0));
        if string(validation.modality)=="modal"
            e=metric.relativeFrequencyError(:);
        else
            e=metric.relativeWeightedFieldError;
        end
        stats=surrogate.study.summarizeErrors(e);
        valid=e(isfinite(e));
        assert(numel(valid)==numel(e) && ~isempty(valid),'study:UndefinedMetric','Undefined validation metrics.');
        saveStarted=tic;
        surrogate.saveModel(fullfile(stage,'model.mat'),model);
        result.saveSeconds=toc(saveStarted);
        result.status="ok";
        result.fitSeconds=fitSeconds;
        result.report=report;
        result.meanError=stats.mean;
        result.medianError=stats.median;
        result.p95Error=stats.p95;
        result.maxError=stats.maximum;
        result.undefinedCount=numel(e)-numel(valid);
        result.caseErrors=metric;
        result.modelHash=string(surrogate.study.hash(fullfile(stage,'model.mat')));
    catch err
        if isnan(fitSeconds)
            fitSeconds=toc(fitStarted);
        end
        result.fitSeconds=fitSeconds;
        result.errorId=string(err.identifier);
        result.message=string(err.message);
    end
    fprintf('%s: %s (fit %.2f s)\n',folder,result.status,result.fitSeconds);
    result.wallSeconds=toc(started);
    save(fullfile(stage,'result.mat'),'result','-v7.3');
    writelines(string(surrogate.study.hash(fullfile(stage,'result.mat'))),fullfile(stage,'result.sha256'));
    [ok,msg]=movefile(stage,folder);
    assert(ok,'study:CheckpointWrite','%s',msg);
end
