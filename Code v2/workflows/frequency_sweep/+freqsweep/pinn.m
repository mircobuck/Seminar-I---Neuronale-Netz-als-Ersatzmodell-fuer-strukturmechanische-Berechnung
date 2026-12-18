function [loss,g,Y] = pinn(w,X,T,c)
%pinn Standardized six-output correction and its scale-invariance penalty.
% The last three columns of X are standardized log L, log E, log rho.
% Each weight matrix ends with a bias row. T=[] requests predictions only.
arguments
    w (:,1) double
    X (:,:) double
    T (:,:) double
    c (1,1) struct
end
[n,d] = size(X);
m = c.width;
depth = c.depth;
train = ~isempty(T);
physics = train && c.beta>0;
assert(d>=3 && n>0 && (~train || isequal(size(T),[n,6])), ...
    'freqsweep:Shape','Invalid PINN data dimensions.')
loss = [];
g = [];
bias = ones(n,1);
A = cell(depth+1,1);
A{1} = [X,bias];
W = cell(depth,1);
slope = cell(depth,1);
curve = cell(depth,1);
zDot = cell(depth,1);
aDot = cell(depth+1,1);
last = 0;
for k = 1:depth
    first = last+1;
    last = last+size(A{k},2)*m;
    W{k} = reshape(w(first:last),[],m);
    Z = A{k}*W{k};
    if physics
        [H,slope{k},curve{k}] = freqsweep.activate(Z,c.activation);
        % Tangents are n-by-3-by-m before activation. At the input the
        % derivative is just a weight row, shared by every training case.
        if k==1
            zDot{k} = reshape(W{k}(d-2:d,:),1,3,m);
        else
            zDot{k} = reshape(aDot{k}*W{k}(1:m,:),n,3,m);
        end
        aDot{k+1} = reshape(zDot{k}.*reshape(slope{k},n,1,m),3*n,m);
    elseif train
        [H,slope{k}] = freqsweep.activate(Z,c.activation);
    else
        H = freqsweep.activate(Z,c.activation);
    end
    A{k+1} = [H,bias];
end
V = reshape(w(last+1:end),m+1,6);
Y = A{end}*V;
if ~train, return, end
err = Y-T;
loss = 0.5*(sum(err.^2,'all')/n+c.ridge*(w'*w));
if physics
    residual = aDot{end}*V(1:m,:);
    loss = loss+0.5*c.beta*sum(residual.^2,'all')/n;
end
if nargout<2, return, end

% Backpropagate the data and the three directional derivatives together.
gV = A{end}'*err;
gA = err*V(1:m,:)';
if physics
    gV(1:m,:) = gV(1:m,:)+c.beta*(aDot{end}'*residual);
    gDot = c.beta*(residual*V(1:m,:)');
end
g = zeros(size(w));
g(last+1:end) = gV(:);
for k = depth:-1:1
    gZ = gA.*slope{k};
    if physics
        % d(phi'(Z) .* Zdot) has terms in both dZ and dZdot.
        gDot = reshape(gDot,n,3,m);
        gZ = gZ+curve{k}.*reshape(sum(gDot.*zDot{k},2),n,m);
        gZdot = gDot.*reshape(slope{k},n,1,m);
    end
    gW = A{k}'*gZ;
    if physics
        if k==1
            gW(d-2:d,:) = gW(d-2:d,:)+reshape(sum(gZdot,1),3,m);
        else
            gZdot = reshape(gZdot,3*n,m);
            gW(1:m,:) = gW(1:m,:)+aDot{k}'*gZdot;
            gDot = gZdot*W{k}(1:m,:)';
        end
    end
    if k>1, gA = gZ*W{k}(1:m,:)'; end
    first = last-numel(gW)+1;
    g(first:last) = gW(:);
    last = first-1;
end
g = g/n+c.ridge*w;
end
