function generate(~,out,cfg,roles)
    % Resume against the exact candidate order, including preassigned reserves.
    designFile=fullfile(out,'candidate_design.mat');
    expectedHash=strtrim(fileread(fullfile(out,'candidate_design.sha256')));
    assert(strcmp(staticstudy.hash(designFile),expectedHash),'study:DesignChanged','Candidate design was changed.');
    a=load(designFile,'design');
    Dsg=a.design;
    names={'L_m','b_m','h_m','E_Pa','nu','Fz_N'};
    femConfig=staticFemConfig(cfg);
    for role=string(roles(:)')
        assert(any(role==["val","interpolation","extrapolation"]),'study:Role','Invalid reference role.');
        folder=fullfile(out,'references',role);
        cases=fullfile(folder,'cases');
        if ~isfolder(cases)
            mkdir(cases);
        end
        if role=="extrapolation"
            groups=1:12;
        else
            groups=0;
        end

        % Keep the checked records for both the dataset and the attempt ledger.
        records=cell(height(Dsg),1);
        selected=[];
        phaseStart=tic;
        startUtc=string(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
        generationCleanup=onCleanup(@()staticstudy.recordGeneration(folder,role,startUtc,phaseStart));
        for g=groups
            rows=find(Dsg.role==role & Dsg.group==g);

            if g==0
                target=cfg.counts.(role);
            else
                target=floor(cfg.counts.extrapolation/12)+(g<=mod(cfg.counts.extrapolation,12));
            end
            successes=0;
            for j=rows(:)'
                if successes==target
                    break;
                end
                id=Dsg.id(j);
                parameters=Dsg{j,names};
                caseFile=fullfile(cases,sprintf('case_%06d.mat',id));
                seal=string(caseFile)+'.sha256';
                if isfile(caseFile) && ~isfile(seal)
                    quarantine=string(caseFile)+'.incomplete_'+string(posixtime(datetime('now','TimeZone','UTC')));
                    [ok,msg]=movefile(caseFile,quarantine);
                    assert(ok,'study:Quarantine','%s',msg);
                end

                if isfile(caseFile)
                    assert(strcmp(staticstudy.hash(caseFile),strtrim(fileread(seal))),'study:CheckpointChanged', ...
                        'FEM checkpoint changed.');
                    saved=load(caseFile,'record');
                    record=saved.record;
                    assert(record.id==id && isequal(record.parameters,parameters) && record.role==role, ...
                        'study:CheckpointChanged',  'Case checkpoint does not match design.');
                else
                    staticstudy.requireBudget(out,20);
                    staticstudy.requireSpace(out);
                    started=tic;
                    status="ok";
                    message="";
                    value=[];
                    try
                        value=solve_case(parameters,femConfig);
                    catch err
                        status="failed";
                        message=string(err.identifier)+": "+string(err.message);
                    end
                    record=struct('id',id,'role',role,'group',g,'parameters',parameters,  'status',  status, ...
                        'message',  message,  'wallSeconds',  toc(started),  'value',  value);
                    temporary=[tempname(cases),'.mat'];
                    save(temporary,'record','-v7.3');
                    [ok,msg]=movefile(temporary,caseFile);
                    assert(ok,'study:Save','%s',msg);
                    writelines(string(staticstudy.hash(caseFile)),seal);
                end
                records{j}=record;
                if record.status=="ok"
                    selected(end+1)=j; %#ok<AGROW>
                    successes=successes+1;
                end
            end
            assert(successes==target,'study:ReservesExhausted','Not enough successful cases for %s group %d.',role,g);
        end
        selected=selected(:);
        n=numel(selected);
        ids=Dsg.id(selected);
        X=Dsg{selected,names};
        accepted=[records{selected}];
        values=[accepted.value];
        xi=values(1).xi;
        w=values(1).w;
        for j=2:n
            assert(isequal(values(j).xi,xi) && isequal(values(j).w,w), ...
                'study:Grid','Inconsistent FEM grid.');
        end
        S=horzcat(values.S);
        Y=vertcat(values.Y);
        seconds=vertcat(values.seconds);
        nodes=vertcat(values.nNodes);

        split="test";
        if role=="val"
            split="val";
        end
        D=struct('schema',"static-displacement-fields-v1",'modality',"static",'split',split,  'id',  ids,  'X', ...
            X,  'S',  S,  'Y',  Y,  'xi',  xi,  'w',  w,  'seconds',  seconds,  'nodes',  nodes);
        design=Dsg(selected,[{'id'},names]);
        design.split=repmat(split,n,1);
        dataFile=fullfile(folder,split+'.mat');
        designFile=fullfile(folder,'design.csv');
        if ~isfile(dataFile)
            save(dataFile,'D','-v7.3');
        else
            old=load(dataFile,'D');
            assert(isequaln(old.D,D),'study:DatasetChanged','Dataset differs from checkpoints.');
        end
        if ~isfile(designFile)
            writetable(design,designFile);
        end
        studyData=surrogate.loadDataset(dataFile);
        assert(isequal(studyData.caseIds,ids));
        if ~isfile(fullfile(folder,'ledger.csv'))
            writeLedger(folder,cases,Dsg,role,records);
        end
        if ~isfile(fullfile(folder,'data.sha256'))
            writelines(string(staticstudy.hash(dataFile)),fullfile(folder,'data.sha256'));
        end
        clear generationCleanup
    end
end

function writeLedger(folder,cases,design,role,records)
    % Include earlier attempts even if a resumed group reached its quota sooner.
    rows=find(design.role==role);
    for j=rows(:)'
        if isempty(records{j})
            file=fullfile(cases,sprintf('case_%06d.mat',design.id(j)));
            if isfile(file)
                saved=load(file,'record');
                records{j}=saved.record;
            end
        end
    end
    attempts=[records{rows}];
    solverSeconds=nan(numel(attempts),1);
    for j=1:numel(attempts)
        if attempts(j).status=="ok"
            solverSeconds(j)=attempts(j).value.seconds;
        end
    end
    ledger=table(vertcat(attempts.id),vertcat(attempts.group),vertcat(attempts.status), ...
        vertcat(attempts.message),vertcat(attempts.wallSeconds),solverSeconds, ...
        'VariableNames',{'id','group','status','message','wall_seconds','solver_seconds'});
    writetable(ledger,fullfile(folder,'ledger.csv'));
end
