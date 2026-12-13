function [prediction,flag,net] = fitStandardizedMlp(A,target,query,seed,width,nBeams)
% One tanh layer and linear outputs. Inputs and targets already standardized.
% Divide the squared error by the number of training beams, even when
% multiple frequency rows from one beam go to a single specialist.
penalty = 1e-3;
X = [A,ones(size(A,1),1)];
d = size(X,2);
stream = RandStream('mt19937ar','Seed',seed);
w0 = [randn(stream,d*width,1)/sqrt(d); ...
    randn(stream,(width+1)*size(target,2),1)/sqrt(width)];
fun = @(w) loss(w,X,target,width,penalty,nBeams);
opts = optimoptions('fminunc','Algorithm','quasi-newton', ...
    'HessianApproximation','bfgs','Display','off', ...
    'SpecifyObjectiveGradient',true,'MaxIterations',2500, ...
    'MaxFunctionEvaluations',7500,'OptimalityTolerance',1e-5);
[w,~,flag] = fminunc(fun,w0,opts);
assert(flag>=0 && all(isfinite(w)),'stepstudy:Optimizer','MLP optimization failed.')
W = reshape(w(1:d*width),d,width);
V = reshape(w(d*width+1:end),width+1,[]);
net = struct('W',W,'V',V,'seed',seed,'flag',flag);
one = ones(size(query,1),1);
prediction = [tanh([query,one]*W),one]*V;
end

function [v,g] = loss(w,X,Y,width,penalty,nBeams)
d = size(X,2);
W = reshape(w(1:d*width),d,width);
V = reshape(w(d*width+1:end),width+1,[]);
Z = tanh(X*W);
H = [Z,ones(size(X,1),1)];
err = H*V-Y;
v = 0.5*(sum(err.^2,'all')/nBeams + penalty*(w'*w));
if nargout>1
    dV = H'*err;
    dW = X'*((err*V(1:end-1,:)').*(1-Z.^2));
    g = [dW(:);dV(:)]/nBeams+penalty*w;
end
end
