function summary = runFrequencyOptimizerPilot(workers)
%runFrequencyOptimizerPilot Compare widths and optimizers on training folds only.
% All methods use the same reference features, folds and seeds as frequency_neural_v1.
arguments
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
prev = path;
reset = onCleanup(@()path(prev));
addpath(root,fullfile(root,'workflows','frequency_neural'),fullfile(root,'workflows','frequency'), ...
    fullfile(root,'workflows','stepped_beam'),'-begin')
base = fullfile(root,'experiments','frequency_v1');
out = fullfile(root,'experiments','frequency_optimizer_pilot');
freqstudy.protocol(base,false)
[D,F,T] = freqstudy.data(base,"training");
idx = T.geometry=="stepped";
D = freqstudy.rows(D,idx);
F = F(idx,:);
folds = readtable(fullfile(base,"folds.csv"));
folds = folds(folds.nTrain==384,:);
assert(isequal(folds.pair,T.pair(idx)) && all(T.split(idx)=="train"))
if workers>0 && isempty(gcp("nocreate"))
    pool = parpool("Threads",workers);
    resetPool = onCleanup(@()delete(pool));
end
parts = cell(12,1);
parfor (job = 1:12,workers)
    seed = 42+floor((job-1)/4);
    fold = 1+mod(job-1,4);
    a = folds.fold~=fold;
    train = freqstudy.rows(D,a);
    valid = freqstudy.rows(D,~a);
    parts{job} = oneFold(train,F(a,:),valid,F(~a,:),seed,fold);
    fprintf('Finished seed %d, fold %d\n',seed,fold)
end
runs = vertcat(parts{:});
assert(height(runs)==480 && all(isfinite(runs.mapePct)) && all(runs.flag>=0))
% Independent reproduction of archived 600-step CV values for width 24.
archive = readtable(fullfile(root,'experiments','frequency_neural_v1','validation.csv'),'TextType','string');
check = archive(archive.geometry=="stepped" & archive.nTrain==384 & archive.candidate==2,:);
probe = runs(runs.width==24 & runs.optimizer=="lbfgs" & runs.budget==600 & runs.method~="mlp",:);
keys = {'method','seed','fold'};
check = sortrows(check,keys);
probe = sortrows(probe,keys);
assert(isequal(check(:,keys),probe(:,keys)) && height(check)==36)
fprintf('Largest absolute difference versus historical CV: %.6g percentage points\n', ...
    max(abs(check.mapePct-probe.mapePct)))
summary = groupsummary(runs,{'method','width','optimizer','budget'},'mean', ...
    {'mapePct','lambdaMapePct','p95Pct','seconds','loss'});
assert(all(summary.GroupCount==12))
if ~isfolder(out), mkdir(out), end
writetable(runs,fullfile(out,'folds.csv'))
writetable(summary,fullfile(out,'summary.csv'))
writetable(table(check.mapePct,probe.mapePct,'VariableNames',{'original','repeat'}),fullfile(out,'reproduction.csv'))
end

function rows = oneFold(A,F,B,G,seed,fold)
rows = cell(40,1);
z = 0;
for width = [24 48]
    for method = ["deeponet","pinn","control","mlp"]
        t = tic;
        if method=="mlp"
            % Control without the three scale inputs = dimensionless modes MLP.
            net = template;
            net.method = method;
            net.keep(end-2:end) = false;
            net.mu = net.mu(1:end-3);
            net.sd = net.sd(1:end-3);
        else
            net = freqnet.fit(A,F,method,width,seed);
            if method=="control", template = net; end
        end
        [obj,w0] = objective(A,F,net);
        if method=="mlp"
            net = lbfgs(net,obj,w0,600);
        end
        elapsed = toc(t);
        paths = cell(5,1);
        paths{1} = score(net,B,G,"lbfgs",600,elapsed);
        t = tic;
        longer = lbfgs(net,obj,net.w,1900);
        paths{2} = score(longer,B,G,"lbfgs",2500,elapsed+toc(t));
        [early,late,seconds] = adam(net,obj,w0);
        paths{3} = score(early,B,G,"adam",600,seconds(1));
        paths{4} = score(late,B,G,"adam",2500,seconds(2));
        t = tic;
        hybrid = lbfgs(net,obj,early.w,1900);
        paths{5} = score(hybrid,B,G,"adam_lbfgs",2500,seconds(1)+toc(t));
        for k = 1:5
            z = z+1;
            rows{z} = [table(method,width,seed,fold),paths{k}];
        end
    end
end
rows = vertcat(rows{:});
end

function [obj,w0] = objective(D,F,net)
% Recreate the initial weights of freqnet.fit, never use fitted weights for Adam.
[X,U] = freqnet.inputs(D,net.method);
X = (X(:,net.keep)-net.mu)./net.sd;
T = (log(F./D.B)-net.offset)./net.scale;
s = RandStream('mt19937ar','Seed',net.seed);
width = net.width;
W = randn(s,size(X,2)+1,width)/sqrt(size(X,2)+1);
if net.method=="deeponet"
    V = randn(s,width+1,8)/sqrt(width+1);
    R = randn(s,size(U,2),8)/sqrt(size(U,2));
    w0 = [W(:);V(:);R(:);0];
    obj = @(w) freqnet.operatorLoss(w,X,U,T,width);
else
    V = randn(s,width+1,6)/sqrt(width);
    w0 = [W(:);V(:)];
    obj = @(w) freqnet.pinnLoss(w,X,T,width,net.beta);
end
if net.method~="mlp", assert(abs(obj(net.w)-net.loss)<1e-8), end
end

function net = lbfgs(net,obj,w,steps)
opts = optimoptions('fminunc','Algorithm','quasi-newton','HessianApproximation','lbfgs', ...
    'MaxIterations',steps,'MaxFunctionEvaluations',3*steps,'OptimalityTolerance',1e-5, ...
    'SpecifyObjectiveGradient',true,'Display','off');
[net.w,net.loss,net.flag] = fminunc(obj,w,opts);
end

function [early,net,elapsed] = adam(net,obj,w)
% Full-batch Adam. Constant learning rate, bias-corrected moments.
clockAdam = tic;
m = zeros(size(w));
v = m;
elapsed = zeros(1,2);
for i = 1:2500
    [~,grad] = obj(w);
    m = .9*m+.1*grad;
    v = .999*v+.001*grad.^2;
    w = w-.01*(m/(1-.9^i))./(sqrt(v/(1-.999^i))+1e-8);
    if i==600
        early = net;
        early.w = w;
        early.loss = obj(w);
        early.flag = 0;
        elapsed(1) = toc(clockAdam);
    end
end
net.w = w;
net.loss = obj(w);
net.flag = 0;
elapsed(2) = toc(clockAdam);
end

function result = score(net,D,F,optimizer,budget,seconds)
P = freqnet.predict(net,D);
metrics = freqstudy.measure(P,F);
result = table(optimizer,budget,metrics(1),mean(100*abs((P./F).^2-1),'all'), ...
    metrics(3),net.flag,net.loss,seconds,'VariableNames', ...
    {'optimizer','budget','mapePct','lambdaMapePct','p95Pct','flag','loss','seconds'});
end
