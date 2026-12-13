function P = predict(net,D)
% Predictions in Hz in the learned rank order, with no sorting or clipping.
if net.method=="beam", P = D.B; return, end
n = size(D.X,1);
if net.method=="experts"
    [~,familyId] = ismember(D.family,net.labels);
    fallback = D.order>net.maxOrder(familyId);
elseif net.method=="shared"
    fallback = D.order>3;
end
if net.constant
    Y = repmat(net.offset,n,1);
else
    if net.rowModel
        X = D.base;
    else
        X = freqstudy.regressionInputs(D,net.variant);
    end
    A = (X(:,net.keep)-net.xMean)./net.xScale;
    A(:,net.invariant) = 0;
    switch net.method
        case {"mlp","pod_mlp"}
            Z = forward(net.model,A);
        case {"gpr","pod_gpr"}
            Z = freqstudy.gpPredict(net.model,A);
        case "rbf"
            phi = surrogate.models.shared.rbfFeatures(A,net.centers,net.cfg.width);
            Z = (phi-net.phiMean)*net.weights;
        case "linear"
            Z = A*net.weights;
        case "shared"
            U = freqstudy.modeRows(A,D);
            Z = reshape(forward(net.model,U),n,6);
        case "experts"
            [U,groups] = freqstudy.modeRows(A,D);
            Z = zeros(n,6);
            for j = 1:4
                if isempty(net.models{j}), continue, end
                idx = groups==net.labels(j) & ~fallback(:);
                if ~any(idx), continue, end
                Z(idx) = forward(net.models{j},U(idx,1:net.dims(j)));
            end
    end
    Y = Z.*net.yScale;
    if net.podRank>0, Y = Y*net.basis'; end
    Y = Y+net.offset;
end
% The uncorrected 1D frequency is the fallback for an absent expert
% or an order the fixed control architecture cannot encode.
if net.rowModel, Y(fallback) = 0; end
switch net.variant
    case "direct"
        P = Y;
    case "scaled"
        P = D.scale.*exp(Y);
    otherwise
        P = D.B.*exp(Y);
end
assert(isreal(P) && all(isfinite(P),'all'),'freqstudy:Prediction','Nonfinite frequency.')
end

function Y = forward(weights,X)
for k = 1:numel(weights)
    Y = [X,ones(size(X,1),1)]*weights{k};
    if k<numel(weights), X = tanh(Y); end
end
end
