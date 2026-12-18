function diagnostics(base,out,T)
%diagnostics New FEM cases, similarity residuals and end-to-end inference time.
old = maxNumCompThreads(1);
reset = onCleanup(@() maxNumCompThreads(old));
new = freshCases(base,out);
bench = cell(10,1);
fresh = cell(26,1);
scaled = cell(26,1);
z = 0;
u = 0;
for g = ["uniform","stepped"]
    main = T.geometry==g & T.split=="main";
    X = T{main,4:11};
    ix = new.geometry==g;
    Q = freqstudy.features(new{ix,{'L_m','b_m','h1_m','r','alpha','E_Pa','nu','rho_kg_m3'}});
    ref = new{ix,"solidHz"+(1:6)};
    A = freqstudy.features(X);
    [variants,factors] = similarityCases(A);
    sets = models(base,out,g);
    for m = 1:numel(sets)
        r = sets{m};
        if m<=3, predict = @freqnet.predict; else, predict = @freqstudy.predict; end
        for j = 1:numel(r.nets)
            net = r.nets{j};
            key = table(g,net.method,net.seed,'VariableNames',{'geometry','method','seed'});
            p = predict(net,Q);
            u = u+1;
            err = abs(p./ref-1)*100;
            fresh{u} = [repmat(key,nnz(ix),1),new(ix,"pair"), ...
                array2table(p,'VariableNames',"predHz"+(1:6)), ...
                table(mean(err,2),max(err,[],2),mean(abs((p./ref).^2-1),2)*100, ...
                'VariableNames',{'mapePct','maxPct','lambdaMapePct'})];
            original = predict(net,A);
            changes = zeros(4,2);
            for h = 1:4
                drift = abs(predict(net,variants{h})./(factors(h)*original)-1)*100;
                changes(h,:) = [mean(drift,'all'),max(drift,[],'all')];
            end
            scaled{u} = [repmat(key,4,1),table(["length";"young";"density";"combined"], ...
                factors','VariableNames',{'change','factor'}),array2table(changes, ...
                'VariableNames',{'meanDriftPct','maxDriftPct'})];
            if j==1
                z = z+1;
                bench{z} = [key,measureTime(net,predict,X)];
            end
        end
    end
end
assert(z==10 && u==26)
writetable(vertcat(bench{:}),fullfile(out,'benchmark.csv'))
writetable(vertcat(fresh{:}),fullfile(out,'fresh_predictions.csv'))
writetable(vertcat(scaled{:}),fullfile(out,'similarity.csv'))
end

function [variants,factors] = similarityCases(A)
scales = [1.1 1 1;1 1.21 1;1 1 1.21;1.1 1.21 1];
factors = (sqrt(scales(:,2)./scales(:,3))./scales(:,1))';
variants = cell(4,1);
for h = 1:4
    X = A.X;
    X(:,[1:3,6,8]) = X(:,[1:3,6,8]).*scales(h,[1 1 1 2 3]);
    B = freqstudy.features(X);
    assert(max(abs(B.B./(A.B*factors(h))-1),[],'all')<1e-6 && isequal(A.mode,B.mode))
    variants{h} = B;
end
end

function sets = models(base,out,g)
new = load(fullfile(out,"models",g+"_384_1.mat"),"records");
sets = new.records;
freeze = readtable(fullfile(base,"freeze.csv"),'TextType','string');
for method = ["mlp","gpr"]
    name = "models/"+g+"_384_1_"+method+"_modes.mat";
    path = fullfile(base,name);
    assert(string(surrogate.study.hash(path))==freeze.sha(freeze.files==name))
    old = load(path,"r");
    sets{end+1} = old.r; %#ok<AGROW>
end
end

function result = measureTime(net,predict,X)
% Same positions and median of per-beam medians as frequency_v1.
pos = round(linspace(1,384,12));
ref = predict(net,freqstudy.features(X));
elapsed = zeros(12,30);
for i = 1:12
    x = X(pos(i),:);
    one = predict(net,freqstudy.features(x));
    assert(max(abs(one./ref(pos(i),:)-1))<1e-6)
    for rep = 1:30
        t = tic;
        predict(net,freqstudy.features(x));
        elapsed(i,rep) = toc(t);
    end
end
batch = zeros(3,1);
for j = 1:3
    t = tic;
    predict(net,freqstudy.features(X));
    batch(j) = toc(t);
end
result = table(median(median(elapsed,2)),median(batch), ...
    'VariableNames',{'predictSeconds','batchSeconds'});
end

function data = freshCases(base,out)
% Case zero is a worked example. Cases 1:12 form a separate stratified sample.
lo = [.60 .060 .080 .30 .10 70e9 .25 2700];
hi = [1.2 .100 .140 .95 .90 210e9 .35 8900];
s = RandStream('mt19937ar','Seed',20261217);
R = rand(s,12,8);
R(:,4) = (R(:,4)+repelem((0:2)',4))/3;
X = [.90 .08 .10 .60 .40 140e9 .30 6000;lo+R.*(hi-lo)];
history = readtable(fullfile(base,'design.csv'));
assert(~any(ismember(round(X(:,1:3),11),round(history{:,4:6},11),'rows')))
U = X;
U(:,4:5) = repmat([1 .5],13,1);
data = [table(repelem(["uniform";"stepped"],13),repmat((0:12)',2,1), ...
    'VariableNames',{'geometry','pair'}),array2table([U;X],'VariableNames',history.Properties.VariableNames(4:11))];
file = fullfile(out,"fresh.csv");
if isfile(file)
    cached = readtable(file,'TextType','string');
    assert(isequal(cached(:,1:2),data(:,1:2)) && max(abs(cached{:,3:10}./data{:,3:10}-1),[],'all')<1e-12)
    assert(string(surrogate.study.hash(file))==strtrim(fileread(fullfile(out,"fresh.sha256"))))
    data = cached;
    return
end
F = zeros(height(data),6);
residual = zeros(height(data),1);
for i = 1:height(data)
    [F(i,:),info] = stepstudy.solid(data{i,3:10},3);
    residual(i) = info.residual;
    assert(info.residual<1e-5)
    fprintf('New 3D solve %d/%d, residual %.2g\n',i,height(data),info.residual)
end
data = [data,array2table(F,'VariableNames',"solidHz"+(1:6)),table(residual)];
writetable(data,file)
writelines(string(surrogate.study.hash(file)),fullfile(out,"fresh.sha256"))
end
