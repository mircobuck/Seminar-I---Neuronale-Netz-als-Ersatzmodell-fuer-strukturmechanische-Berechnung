function [loss,g,Y] = deeponet(w,X,U,T,c)
%deeponet Evaluate the discrete six-rank operator and its analytic gradient.
% X is standardized without a bias. U includes the trunk bias and stacks
% beams by rank. Empty T requests only the standardized predictions Y.
% Pack weights by columns: branch layers, linear head, trunk, shared bias.
arguments
    w (:,1) double
    X (:,:) double
    U (:,:) double
    T (:,:) double
    c (1,1) struct
end
n = size(X,1);
p = c.latent;
bias = ones(n,1);
A = cell(c.depth+1,1);
W = cell(c.depth,1);
slope = cell(c.depth,1);
A{1} = [X,bias];
last = 0;
backprop = ~isempty(T) && nargout>=2;
for k = 1:c.depth
    first = last+1;
    last = last+size(A{k},2)*c.width;
    W{k} = reshape(w(first:last),[],c.width);
    Z = A{k}*W{k};
    if backprop
        [H,slope{k}] = freqsweep.activate(Z,c.activation);
    else
        H = freqsweep.activate(Z,c.activation);
    end
    A{k+1} = [H,bias];
end
cut = last+(c.width+1)*p;
V = reshape(w(last+1:cut),[],p);
R = reshape(w(cut+1:end-1),[],p);
B = A{end}*V;
Q = tanh(U*R);
queries = reshape(Q,n,6,p);
coeffs = reshape(B,n,1,p);
Y = sum(queries.*coeffs,3)+w(end);
loss = [];
g = [];
if isempty(T), return, end
e = Y-T;
loss = .5*(sum(e.^2,'all')/n+c.ridge*(w'*w));
if ~backprop, return, end

% Each branch vector contributes to all six ranks of its own beam.
delta = e/n;
dQ = reshape(coeffs.*delta,6*n,p);
dR = U'*(dQ.*(1-Q.^2));
dB = reshape(sum(queries.*delta,2),n,p);
dV = A{end}'*dB;
dH = dB*V(1:end-1,:)';
dW = cell(c.depth,1);
for k = c.depth:-1:1
    dZ = dH.*slope{k};
    dW{k} = reshape(A{k}'*dZ,[],1);
    if k>1
        dH = dZ*W{k}(1:end-1,:)';
    end
end
g = [vertcat(dW{:});dV(:);dR(:);sum(delta,'all')]+c.ridge*w;
end
