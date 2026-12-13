function net = fit(D,F,method,variant,cfg,seed)
% Fit from training beams only. Rows of F are the six sorted 3D labels.
method = string(method);
variant = string(variant);
n = size(D.X,1);
assert(isequal(size(F),[n,6]) && n>0 && all(isfinite(F) & F>0,'all'), ...
    'freqstudy:Labels','Expected six positive FEM frequencies per training beam.')
net = struct('method',method,'variant',variant,'cfg',cfg,'seed',seed, ...
    'flag',[],'podRank',0,'rowModel',any(method==["shared","experts"]));
if method=="beam", return, end
switch variant
    case "direct"
        Y = F;
    case "scaled"
        Y = log(F./D.scale);
    case {"mf","modes"}
        Y = log(F./D.B);
    otherwise
        error('freqstudy:Variant','Unknown variant %s.',variant)
end
net.offset = mean(Y,1);
constant = all(Y==Y(1,:),1);
net.offset(constant) = Y(1,constant);
net.yScale = std(Y,0,1);
net.yScale(constant) = 0;
if method=="experts"
    net.labels = ["By","Bz","T","A"];
    net.maxOrder = [3 3 2 1];
    net.maxOrder(~ismember(net.labels,D.family(:))) = 0;
end
Y = Y-net.offset;
net.constant = method=="mean" || all(constant);
if net.constant, return, end

if net.rowModel
    X = D.base; p = size(X,2);
else
    [X,p] = freqstudy.regressionInputs(D,variant);
end
% Drop invariant columns including absent one-hot levels. Keep the two
% earlier row controls at their original widths with zero inactive columns.
fixed = all(X==X(1,:),1);
net.keep = ~fixed | net.rowModel;
if ~any(net.keep), net.constant = true; return, end
mu = [mean(X(:,1:p),1),zeros(1,size(X,2)-p)];
sd = [std(X(:,1:p),0,1),ones(1,size(X,2)-p)];
mu(fixed) = X(1,fixed); sd(fixed) = 1;
net.xMean = mu(net.keep);
net.xScale = sd(net.keep);
net.invariant = fixed(net.keep);
A = (X(:,net.keep)-net.xMean)./net.xScale;

% Centered SVD in the chosen target space. Rank six is a rotation.
if cfg.rank>0
    [~,S,V] = svd(Y,'econ');
    s = diag(S);
    net.podRank = min(cfg.rank,nnz(s>max(size(Y))*eps(max(s))));
    if net.podRank==0, net.constant = true; return, end
    net.basis = V(:,1:net.podRank);
    Y = Y*net.basis;
    net.yScale = std(Y,0,1);
end
scale = net.yScale; scale(scale==0) = 1;
T = Y./scale;
switch method
    case {"mlp","pod_mlp"}
        [net.model,net.flag] = freqstudy.tanhFit(A,T,seed,cfg.widths,n,cfg.lambda);
    case {"gpr","pod_gpr"}
        [net.model,net.flag] = freqstudy.gpFit(A,T,cfg);
    case "rbf"
        % Greedy maximin, starting at the point nearest the centroid.
        % Use all distinct points when the requested fraction is one.
        C = unique(A,'rows','stable');
        count = min(size(C,1),ceil(cfg.centerFraction*n));
        if count<size(C,1)
            rows = zeros(count,1);
            [~,rows(1)] = min(sum((C-mean(A,1)).^2,2));
            d = inf(size(C,1),1);
            for k = 2:count
                d = min(d,sum((C-C(rows(k-1),:)).^2,2));
                [~,rows(k)] = max(d);
            end
            C = C(rows,:);
        end
        net.centers = C;
        phi = surrogate.models.shared.rbfFeatures(A,C,cfg.width);
        net.phiMean = mean(phi,1);
        phi = phi-net.phiMean;
        net.weights = (phi'*phi+cfg.lambda*eye(count))\(phi'*T);
    case "linear"
        net.weights = (A'*A+cfg.lambda*eye(size(A,2)))\(A'*T);
    case "shared"
        U = freqstudy.modeRows(A,D);
        [net.model,net.flag] = freqstudy.tanhFit(U,T(:),seed,cfg.widths,n,cfg.lambda);
    case "experts"
        [U,groups] = freqstudy.modeRows(A,D);
        z = T(:);
        net.models = cell(1,4);
        net.dims = 4+net.maxOrder;
        net.flag = nan(1,4);
        for j = 1:4
            idx = groups==net.labels(j);
            if ~any(idx), continue, end
            [net.models{j},net.flag(j)] = freqstudy.tanhFit( ...
                U(idx,1:net.dims(j)),z(idx),seed+1000*(j-1),cfg.widths(j),n,cfg.lambda);
        end
    otherwise
        error('freqstudy:Method','Unknown method %s.',method)
end
end
