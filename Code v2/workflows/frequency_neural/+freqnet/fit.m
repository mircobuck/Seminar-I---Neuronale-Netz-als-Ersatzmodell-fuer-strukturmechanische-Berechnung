function net = fit(D,F,method,width,seed)
%fit Fit one of three log corrections using only complete training beams.
arguments
    D (1,1) struct
    F (:,6) double {mustBeFinite,mustBePositive}
    method (1,1) string {mustBeMember(method,["deeponet","pinn","control"])}
    width (1,1) double {mustBeInteger,mustBePositive}
    seed (1,1) double {mustBeInteger,mustBeNonnegative}
end
assert(isequal(size(D.B),size(F)) && size(F,1)>1,'freqnet:Rows','Invalid training set.')
[X,U] = freqnet.inputs(D,method);
keep = any(X~=X(1,:),1);
continuous = 1:5;
if method~="deeponet"
    assert(all(keep(end-2:end)),'freqnet:Scales','Training needs variation in L, E and density.')
    continuous = [continuous,size(X,2)+(-2:0)];
end
mu = zeros(1,size(X,2)); sd = ones(1,size(X,2));
mu(continuous) = mean(X(:,continuous),1);
sd(continuous) = std(X(:,continuous),0,1);
net = struct('method',method,'variant',"modes",'seed',seed,'width',width, ...
    'keep',keep,'mu',mu(keep),'sd',sd(keep),'beta',10*double(method=="pinn"));
X = (X(:,keep)-net.mu)./net.sd;
Y = log(F./D.B);
net.offset = mean(Y,1);
net.scale = std(Y,0,1);
net.scale(net.scale==0) = 1;
T = (Y-net.offset)./net.scale;
s = RandStream('mt19937ar','Seed',seed);
W = randn(s,size(X,2)+1,width)/sqrt(size(X,2)+1);
if method=="deeponet"
    V = randn(s,width+1,8)/sqrt(width+1);
    R = randn(s,size(U,2),8)/sqrt(size(U,2));
    w0 = [W(:);V(:);R(:);0];
    obj = @(w) freqnet.operatorLoss(w,X,U,T,width);
else
    V = randn(s,width+1,6)/sqrt(width);
    w0 = [W(:);V(:)];
    obj = @(w) freqnet.pinnLoss(w,X,T,width,net.beta);
end
options = optimoptions('fminunc','Algorithm','quasi-newton','HessianApproximation','lbfgs', ...
    'SpecifyObjectiveGradient',true,'MaxIterations',600,'MaxFunctionEvaluations',1800, ...
    'OptimalityTolerance',1e-5,'Display','off');
[net.w,net.loss,net.flag,info] = fminunc(obj,w0,options);
net.iterations = info.iterations;
assert(net.flag>=0 && all(isfinite(net.w)) && isfinite(net.loss),'freqnet:Fit','Optimizer failed.')
end
