function compareStepOptimizers(model)
% Compare four training methods on the same stepped-beam holdout.
arguments
    model (1,1) string {mustBeMember(model,["DirectMLP","MultiFidelityMLP"])}
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
oldPath = path;
oldRng = rng;
restorePath = onCleanup(@() path(oldPath));
restoreRng = onCleanup(@() rng(oldRng));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
source = fullfile(root,'experiments','stepped_beam_learningcurve');
T = stepstudy.curveReferences(root,source,0,true); % read-only, no FEM
nThreads = maxNumCompThreads(1);
restoreThreads = onCleanup(@() maxNumCompThreads(nThreads));
a = T.split=="train";
q = T.split=="test";
assert(isequal(T.beam(a),(1:384)') && isequal(T.beam(q),(385:480)'))
X = T{:,["L_m","b_m","h1_m","r","alpha","E_Pa","nu","rho_kg_m3"]};
F = T{:,"solidHz"+(1:6)};
if model=="DirectMLP"
    out = fullfile(root,'experiments','stepped_beam_direct_optimizers_384');
    features = X;
    Y = F(a,:);
    toHz = @(y) y;
else
    out = fullfile(root,'experiments','stepped_beam_optimizers_384');
    features = [X(:,2:3)./X(:,1),X(:,[4 5 7])];
    B = stepstudy.beam(X);
    Y = log(F(a,:)./B(a,:));
    toHz = @(y) B(q,:).*exp(y);
end
xMean = mean(features(a,:),1);
xStd = std(features(a,:),0,1);
Z = [(features-xMean)./xStd,ones(height(T),1)];
yMean = mean(Y);
yStd = std(Y);
target = (Y-yMean)./yStd;
trainX = Z(a,:);
methods = ["BFGS","Adam","LM","BR"];
seeds = 42:44;
lambda = 1e-3;
budget = 2500;
% Warm each implementation on training rows only. Verify derivatives before timing.
d = size(trainX,2); % includes bias
w0 = initialWeights(41,d);
checkDerivatives(w0,trainX,target,lambda)
for name = methods
    fitOne(name,w0,trainX,target,lambda,2);
end
runs = cell(numel(seeds),numel(methods));
weights = zeros(numel(w0),numel(seeds),numel(methods));
for i = 1:numel(seeds)
    seed = seeds(i);
    w0 = initialWeights(seed,d);
    for j = circshift(1:numel(methods),1-i)
        method = methods(j);
        start = tic;
        [w,iterations,stop] = fitOne(method,w0,trainX,target,lambda,budget);
        seconds = toc(start);
        assert(isequal(size(w),size(w0)) && all(isfinite(w)))
        weights(:,i,j) = w;
        trainRMSE = sqrt(mean((forward(w,trainX)-target).^2,'all'));
        runs{i,j} = table(method,seed,seconds,iterations,stop,trainRMSE);
        fprintf('%s seed %d: %d iterations in %.3f s, %s\n',method,seed,iterations,seconds,stop)
    end
end
% Only score once all fits are complete. Preserve rank order without clipping.
runs = vertcat(runs{:});
pred = cell(height(runs),1);
for k = 1:height(runs)
    freq = toHz(forward(weights(:,k),Z(q,:)).*yStd+yMean);
    err = 100*abs(freq./F(q,:)-1);
    assert(all(isfinite(err),'all'))
    % A direct linear output may be negative. Score it without clipping.
    runs.nonPositiveHz(k) = nnz(freq<=0);
    assert(model=="DirectMLP" || runs.nonPositiveHz(k)==0)
    st = surrogate.study.summarizeErrors(err);
    runs.mapePct(k) = st.mean;
    runs.p95Pct(k) = st.p95;
    runs.maxPct(k) = st.maximum;
    runs.allSixWithin1Pct(k) = nnz(max(err,[],2)<=1);
    runs.unsortedBeams(k) = nnz(any(diff(freq,1,2)<0,2));
    flat = @(A) reshape(A.',[],1);
    pred{k} = table(repmat(runs.method(k),576,1),repmat(runs.seed(k),576,1), ...
        repelem(T.beam(q),6),repmat((1:6)',96,1),flat(F(q,:)),flat(freq),flat(err), ...
        'VariableNames',{'method','seed','beam','rank','solidHz','predictionHz','errorPct'});
end
pred = vertcat(pred{:});
baseline = readtable(fullfile(source,'predictions.csv'));
ref = sortrows(baseline(baseline.nTrain==384,:),{'seed','beam','rank'});
bfgs = sortrows(pred(pred.method=="BFGS",:),{'seed','beam','rank'});
keys = ["seed","beam","rank"];
assert(isequal(bfgs(:,keys),ref(:,keys)) && max(abs(bfgs.solidHz-ref.solidHz))<1e-8)
deltaHz = max(abs(bfgs.predictionHz-ref.(model+"Hz")));
fprintf('BFGS vs. archived predictions: max difference %.9g Hz\n',deltaHz)
results = groupsummary(runs,"method","mean",["mapePct","p95Pct","allSixWithin1Pct"]);
peaks = groupsummary(runs,"method","max","maxPct");
times = groupsummary(runs,"method","median","seconds");
results = join(join(results,peaks(:,["method","max_maxPct"])),times(:,["method","median_seconds"]));
results = sortrows(results,"mean_mapePct");
disp(results)
if ~isfolder(out), mkdir(out), end
writetable(runs,fullfile(out,'by_run.csv'))
writetable(pred,fullfile(out,'predictions.csv'))
writetable(results,fullfile(out,'summary.csv'))
save(fullfile(out,'models.mat'),'model','methods','seeds','weights','xMean','xStd', ...
    'yMean','yStd','lambda','budget','deltaHz')
end

function w = initialWeights(seed,d)
stream = RandStream('mt19937ar','Seed',seed);
w = [randn(stream,d*12,1)/sqrt(d);randn(stream,13*6,1)/sqrt(12)];
end

function [W,V] = unpack(w,d)
W = reshape(w(1:d*12),d,12);
V = reshape(w(d*12+1:end),13,6);
end

function [output,Z,H,V] = forward(w,X)
[W,V] = unpack(w,size(X,2));
Z = tanh(X*W);
H = [Z,ones(size(X,1),1)];
output = H*V;
end

function [v,g] = objective(w,X,Y,lambda)
[P,Z,H,V] = forward(w,X);
err = P-Y;
v = 0.5*(sum(err.^2,'all')/size(X,1) + lambda*(w'*w));
if nargout>1
    dV = H'*err;
    dW = X'*((err*V(1:end-1,:)').*(1-Z.^2));
    g = [dW(:);dV(:)]/size(X,1)+lambda*w;
end
end

function [r,J] = residuals(w,X,Y,lambda)
% Squared norm equals twice the BFGS objective including all bias terms.
[P,Z,H,V] = forward(w,X);
n = size(X,1);
r = [reshape(P-Y,[],1)/sqrt(n);sqrt(lambda)*w];
if nargout>1
    d = size(X,2);
    hidden = reshape(X,n,1,d,1).*reshape(1-Z.^2,n,1,1,12);
    dW = reshape(hidden.*reshape(V(1:12,:)',1,6,1,12),6*n,d*12);
    J = [[dW,kron(eye(6),H)]/sqrt(n);sqrt(lambda)*eye(numel(w))];
end
end

function checkDerivatives(w,X,Y,lambda)
[v,g] = objective(w,X,Y,lambda);
[r,J] = residuals(w,X,Y,lambda);
assert(abs(2*v-r'*r)<1e-10 && norm(J'*r-g,inf)<1e-10)
p = sin((1:numel(w))');
h = 1e-6;
d = (residuals(w+h*p,X,Y,lambda)-residuals(w-h*p,X,Y,lambda))/(2*h);
assert(norm(d-J*p,inf)<1e-7)
end

function [w,iterations,stop] = fitOne(method,w0,X,Y,lambda,budget)
switch method
    case "BFGS"
        opts = optimoptions('fminunc','Algorithm','quasi-newton', ...
            'HessianApproximation','bfgs','Display','off', ...
            'SpecifyObjectiveGradient',true,'MaxIterations',budget, ...
            'MaxFunctionEvaluations',3*budget,'OptimalityTolerance',1e-5);
        [w,~,flag,info] = fminunc(@(u) objective(u,X,Y,lambda),w0,opts);
        assert(flag>=0,info.message)
        iterations = info.iterations;
        stop = "fminunc "+flag;
    case "Adam"
        % Full-batch Adam with coupled L2 and a fixed cosine schedule.
        w = w0;
        m = zeros(size(w));
        v = m;
        for t = 1:budget
            [~,g] = objective(w,X,Y,lambda);
            m = .9*m+.1*g;
            v = .999*v+.001*g.^2;
            rate = .0001+.00495*(1+cos(pi*(t-1)/(budget-1)));
            w = w-rate*(m/(1-.9^t))./(sqrt(v/(1-.999^t))+1e-8);
        end
        iterations = budget;
        stop = "fixed schedule";
    case "LM"
        opts = optimoptions('lsqnonlin','Algorithm','levenberg-marquardt', ...
            'Display','off','SpecifyObjectiveGradient',true,'MaxIterations',budget, ...
            'MaxFunctionEvaluations',3*budget,'FunctionTolerance',1e-10);
        [w,~,~,flag,info] = lsqnonlin(@(u) residuals(u,X,Y,lambda),w0,[],[],opts);
        assert(flag>=0,info.message)
        iterations = info.iterations;
        stop = "lsqnonlin "+flag;
    case "BR"
        % trainbr determines its own regularization. Bypass automatic scaling
        % and splitting, and supply exactly the same weights and biases.
        A = X(:,1:end-1)';
        net = feedforwardnet(12,'trainbr');
        net.inputs{1}.processFcns = {};
        net.outputs{2}.processFcns = {};
        net.divideFcn = 'dividetrain';
        net.trainParam.showWindow = false;
        net.trainParam.showCommandLine = false;
        net.trainParam.epochs = budget;
        net = configure(net,A,Y');
        [W,V] = unpack(w0,size(X,2));
        net.IW{1,1} = W(1:end-1,:)';
        net.b{1} = W(end,:)';
        net.LW{2,1} = V(1:end-1,:)';
        net.b{2} = V(end,:)';
        assert(max(abs(net(A)'-forward(w0,X)),[],'all')<1e-10)
        [net,tr] = train(net,A,Y');
        assert(numel(tr.trainInd)==size(X,1) && isempty(tr.valInd) && isempty(tr.testInd))
        w = [reshape([net.IW{1,1},net.b{1}]',[],1);reshape([net.LW{2,1},net.b{2}]',[],1)];
        assert(max(abs(net(A)'-forward(w,X)),[],'all')<1e-10)
        iterations = tr.num_epochs;
        stop = string(tr.stop);
end
end
