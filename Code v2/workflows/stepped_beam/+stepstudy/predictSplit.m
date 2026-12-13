function [P,flags] = predictSplit(X,F,B,Q,Bq,seed)
%predictSplit Fit to whole training beams and predict all unseen geometries.
% Q and Bq contain only geometry/material and 1D outputs at the query.
Y = F;
residual = log(Y./B);
offset = mean(residual,1);
features = @(x) [x(:,2:3)./x(:,1),x(:,[4 5 7])];
scale = @(x) sqrt(x(:,6)./x(:,8))./x(:,1);
[A,q] = standardize(features(X),features(Q));
[raw,qRaw] = standardize(X,Q);
flags = zeros(1,3);
[direct,flags(1)] = stepstudy.mlp(raw,Y,qRaw,seed);
[scaled,flags(2)] = stepstudy.mlp(A,log(Y./scale(X)),q,seed);
[delta,flags(3)] = stepstudy.mlp(A,residual,q,seed);
% Two additional low-complexity controls for the same correction target.
weights = (A'*A + 1e-3*eye(size(A,2)))\(A'*(residual-offset));
P = struct('Beam1D',Bq,'DirectMLP',direct, ...
    'ScaledMLP',scale(Q).*exp(scaled),'MultiFidelityMLP',Bq.*exp(delta), ...
    'MeanCorrection',Bq.*exp(offset), ...
    'LinearCorrection',Bq.*exp(offset+q*weights));
end

function [A,q] = standardize(A,q)
center = mean(A,1);
spread = std(A,0,1);
spread(spread==0) = 1;
A = (A-center)./spread;
q = (q-center)./spread;
end
