function net = fit(D,F,c,seed,budget)
%fit Fit all transformations and one network on complete training beams.
arguments
    D (1,1) struct
    F (:,6) double {mustBeFinite,mustBePositive}
    c (1,1) struct
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
    budget (1,1) double {mustBeInteger,mustBePositive}
end
assert(isequal(size(F),size(D.B)) && size(F,1)>1)
clockFit = tic;
[X,U] = freqsweep.inputs(D,c);
keep = any(X~=X(1,:),1);
cols = 1:5;
if c.latent==0
    assert(all(keep(end-2:end)),'freqsweep:Scale','Missing scale variation.')
    cols = [cols,size(X,2)+(-2:0)];
end
mu = zeros(1,size(X,2));
sd = ones(1,size(X,2));
mu(cols) = mean(X(:,cols),1);
sd(cols) = std(X(:,cols),0,1);
net = struct('config',c,'seed',seed,'budget',budget,'keep',keep,'mu',mu(keep),'sd',sd(keep));
X = (X(:,keep)-net.mu)./net.sd;
Y = log(F./D.B);
net.offset = mean(Y,1);
net.scale = std(Y,0,1);
net.scale(net.scale==0) = 1;
T = (Y-net.offset)./net.scale;
w = initialize(c,size(X,2),size(U,2),seed);
if c.latent>0
    obj = @(v) freqsweep.deeponet(v,X,U,T,c);
else
    obj = @(v) freqsweep.pinn(v,X,T,c);
end
[net.w,net.loss,net.iterations,net.calls,net.flag] = minimize(obj,w,c,budget);
net.seconds = toc(clockFit);
assert(net.flag>=0 && isfinite(net.loss) && all(isfinite(net.w)), ...
    'freqsweep:Fit','Optimizer failed for ID %d and seed %d.',c.id,seed)
end

function w = initialize(c,d,q,seed)
% Match the one-layer pilot and keep the initialization paired across methods.
s = RandStream('mt19937ar','Seed',seed);
W = cell(c.depth+1,1);
m = c.width;
for k = 1:c.depth
    W{k} = randn(s,(d+1)*m,1)/sqrt(d+1);
    d = m;
end
if c.latent>0
    V = randn(s,(m+1)*c.latent,1)/sqrt(m+1);
    R = randn(s,q*c.latent,1)/sqrt(q);
    W{end} = [V;R;0];
else
    W{end} = randn(s,(m+1)*6,1)/sqrt(m);
end
w = vertcat(W{:});
end

function [w,loss,it,calls,flag] = minimize(obj,w,c,budget)
switch c.optimizer
    case "adam"
        a = budget;
    case "hybrid"
        a = floor(budget/4);
    case "lbfgs"
        a = 0;
    otherwise
        error('freqsweep:Optimizer','Invalid optimizer.')
end
if a>0
    m = zeros(size(w));
    v = m;
    for t = 1:a
        [~,g] = obj(w);
        m = .9*m+.1*g;
        v = .999*v+.001*g.^2;
        w = w-c.rate*(m/(1-.9^t))./(sqrt(v/(1-.999^t))+1e-8);
    end
end
if a==budget
    loss = obj(w);
    it = a;
    calls = a+1;
    flag = 0;
else
    opts = optimoptions('fminunc','Algorithm','quasi-newton','HessianApproximation','lbfgs', ...
        'SpecifyObjectiveGradient',true,'Display','off','MaxIterations',budget-a, ...
        'MaxFunctionEvaluations',3*(budget-a),'OptimalityTolerance',1e-5);
    [w,loss,flag,info] = fminunc(obj,w,opts);
    it = a+info.iterations;
    calls = a+info.funcCount;
end
end
