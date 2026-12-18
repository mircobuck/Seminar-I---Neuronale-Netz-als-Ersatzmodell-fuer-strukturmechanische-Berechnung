function extended = longBudget(base,out)
%longBudget Sensitivity only, preserving the CV choice and main checkpoints.
% Restart L-BFGS once from each N=384 solution up to 2500 total iterations.
file = fullfile(out,"long_budget.mat");
pin = fullfile(out,"long_budget.sha256");
sources = [fullfile(out,'freeze.csv');string(mfilename('fullpath'))+".m"];
if isfile(pin)
    actual = arrayfun(@(f) string(surrogate.study.hash(f)),[sources;file]);
    assert(isequal(actual,readlines(pin,'EmptyLineRule','skip')),'freqnet:Changed','Budget run changed.')
    saved = load(file,"extended");
    extended = saved.extended;
    return
end
[D,F,T] = freqstudy.data(base,"training");
extended = cell(2,3,3);
geometries = ["uniform","stepped"];
for i = 1:2
    g = geometries(i);
    idx = T.geometry==g;
    A = freqstudy.rows(D,idx);
    saved = load(fullfile(out,"models",g+"_384_1.mat"),"records");
    for m = 1:3
        for k = 1:3
            net = saved.records{m}.nets{k};
            t = tic;
            net = continueFit(net,A,F(idx,:));
            net.extraSeconds = toc(t);
            extended{i,m,k} = net;
        end
        fprintf('Budget check %s %s complete\n',g,net.method)
    end
end
save(file,"extended")
writelines(arrayfun(@(f) string(surrogate.study.hash(f)),[sources;file]),pin)
end

function net = continueFit(net,D,F)
[X,U] = freqnet.inputs(D,net.method);
X = (X(:,net.keep)-net.mu)./net.sd;
T = (log(F./D.B)-net.offset)./net.scale;
if net.method=="deeponet"
    obj = @(w) freqnet.operatorLoss(w,X,U,T,net.width);
else
    obj = @(w) freqnet.pinnLoss(w,X,T,net.width,net.beta);
end
assert(abs(obj(net.w)-net.loss)<1e-8,'freqnet:Budget','Training objective mismatch.')
options = optimoptions('fminunc','Algorithm','quasi-newton','HessianApproximation','lbfgs', ...
    'SpecifyObjectiveGradient',true,'MaxIterations',2500-net.iterations, ...
    'MaxFunctionEvaluations',5700,'OptimalityTolerance',1e-5,'Display','off');
[w,loss,flag,info] = fminunc(obj,net.w,options);
assert(flag>=0 && all(isfinite(w)) && isfinite(loss),'freqnet:Budget','Optimizer failed.')
net.w = w;
net.loss = loss;
net.flag = flag;
net.iterations = net.iterations+info.iterations;
end
