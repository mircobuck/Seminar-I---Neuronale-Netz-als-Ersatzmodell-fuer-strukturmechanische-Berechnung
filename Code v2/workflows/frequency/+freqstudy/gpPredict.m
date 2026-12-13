function Z = gpPredict(model,A)
% Posterior mean of the standardized training targets.
Z = zeros(size(A,1),numel(model.active));
for j = find(model.active)
    K = freqstudy.gpKernel(A,model.X,model.theta(:,j),model.kernel);
    Z(:,j) = K*model.alpha(:,j);
end
end
