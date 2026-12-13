function [model,flag] = gpFit(A,T,cfg)
% One exact GP for each nonconstant standardized target. Its mean is the
% training offset removed in fit.m. The fixed sigma is a standard deviation.
[n,d] = size(A);
p = size(T,2);
model = struct('X',A,'kernel',cfg.kernel,'theta',zeros(d+1,p), ...
    'alpha',zeros(n,p),'active',any(T~=0,1),'nll',nan(1,p));
flag = nan(1,p);
% A single deterministic start scaled to distances in the fitting subset.
% Use log scales. A smooth bound avoids overflow at very long line searches.
limit = [5*ones(d,1);3];
length0 = max(1,sqrt(sum(var(A,0,1))));
start = [log(length0)*ones(d,1);0];
u0 = limit.*atanh(start./limit);
options = optimoptions('fminunc','Algorithm','quasi-newton', ...
    'HessianApproximation','bfgs','SpecifyObjectiveGradient',true, ...
    'Display','off','MaxIterations',120,'MaxFunctionEvaluations',300, ...
    'OptimalityTolerance',1e-5,'FunctionTolerance',1e-7);
for j = find(model.active)
    y = T(:,j);
    obj = @(u) objective(u,A,y,cfg.kernel,cfg.sigma,limit);
    [u,model.nll(j),flag(j)] = fminunc(obj,u0,options);
    assert(isfinite(model.nll(j)) && all(isfinite(u)), ...
        'freqstudy:Optimizer','Nonfinite GP fit.')
    theta = limit.*tanh(u./limit);
    model.theta(:,j) = theta;
    K = freqstudy.gpKernel(A,[],theta,cfg.kernel);
    K(1:n+1:end) = K(1:n+1:end)+cfg.sigma^2;
    R = chol(K);
    model.alpha(:,j) = R\(R'\y);
end
end

function [v,g] = objective(u,A,y,kernel,sigma,limit)
% Negative log marginal likelihood. Differentiate w.r.t. log length
% scales and log signal standard deviation, then apply the bound Jacobian.
s = tanh(u./limit);
theta = limit.*s;
[K,factor,Z] = freqstudy.gpKernel(A,[],theta,kernel);
n = size(A,1);
C = K;
C(1:n+1:end) = C(1:n+1:end)+sigma^2;
R = chol(C);
a = R'\y;
v = 0.5*(a'*a+n*log(2*pi))+sum(log(diag(R)));
if nargout<2, return, end
alpha = R\a;
Ri = R\eye(n);
W = Ri*Ri'-alpha*alpha';
amplitude = sum(W.*K,'all');
% For symmetric H, 1/2 sum H_ij (z_i-z_j)^2 = z' (diag(H1)-H) z.
% This avoids materializing an n-by-n-by-d derivative tensor.
H = W.*factor;
lengths = sum(Z.*(sum(H,2).*Z-H*Z),1)';
g = [lengths;amplitude].*(1-s.^2);
end
