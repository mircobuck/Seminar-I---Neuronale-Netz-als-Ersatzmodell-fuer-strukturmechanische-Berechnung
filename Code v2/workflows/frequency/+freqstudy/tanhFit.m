function [weights,flag] = tanhFit(A,T,seed,widths,nBeams,lambda)
% Train a tanh network with a linear output. The objective weights each
% beam equally, including for single-mode rows and separately fit experts.
dims = [size(A,2),widths,size(T,2)];
counts = (dims(1:end-1)+1).*dims(2:end);
% Use the original solver for the matched one-hidden-layer controls.
if isscalar(widths) && sum(counts)<=256 && lambda==1e-3
    [~,flag,m] = stepstudy.fitStandardizedMlp(A,T,A(1,:),seed,widths,nBeams);
    weights = {m.W,m.V};
    return
end
% Store biases as the last row of the previous layer's weights.
cuts = [0,cumsum(counts)];
stream = RandStream('mt19937ar','Seed',seed);
w0 = zeros(cuts(end),1);
for j = 1:numel(counts)
    scale = sqrt(dims(j)+(j==1));
    w0(cuts(j)+1:cuts(j+1)) = randn(stream,counts(j),1)/scale;
end
algorithm = 'bfgs';
if numel(w0)>256, algorithm = 'lbfgs'; end
options = optimoptions('fminunc','Algorithm','quasi-newton', ...
    'HessianApproximation',algorithm,'SpecifyObjectiveGradient',true, ...
    'MaxIterations',2500,'MaxFunctionEvaluations',7500, ...
    'OptimalityTolerance',1e-5,'Display','off');
X = [A,ones(size(A,1),1)];
obj = @(w) loss(w,X,T,dims,cuts,nBeams,lambda);
[w,~,flag] = fminunc(obj,w0,options);
assert(flag>=0 && all(isfinite(w)),'freqstudy:Optimizer','MLP optimization failed.')
weights = unpack(w,dims,cuts);
end

function W = unpack(w,dims,cuts)
W = cell(1,numel(dims)-1);
for j = 1:numel(W)
    W{j} = reshape(w(cuts(j)+1:cuts(j+1)),dims(j)+1,dims(j+1));
end
end

function [v,g] = loss(w,X,T,dims,cuts,n,lambda)
W = unpack(w,dims,cuts);
states = cell(1,numel(W));
states{1} = X;
for j = 1:numel(W)-1
    states{j+1} = [tanh(states{j}*W{j}),X(:,end)];
end
e = states{end}*W{end}-T;
v = 0.5*(sum(e.^2,'all')/n+lambda*(w'*w));
if nargout<2, return, end
g = lambda*w;
delta = e/n;
for j = numel(W):-1:1
    ix = cuts(j)+1:cuts(j+1);
    g(ix) = g(ix)+reshape(states{j}'*delta,[],1);
    if j>1
        delta = (delta*W{j}(1:end-1,:)').*(1-states{j}(:,1:end-1).^2);
    end
end
end
