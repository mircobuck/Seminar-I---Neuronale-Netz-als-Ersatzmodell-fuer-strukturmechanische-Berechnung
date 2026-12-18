function [X,U] = inputs(D,method)
%inputs Exact two-segment profile for the branch and discrete mode queries.
if method=="deeponet"
    X = D.base;
    % One row per (beam,rank), all beams at rank 1 first. Nothing from 3D.
    rank = repelem(eye(6),size(X,1),1);
    U = [rank,D.family(:)==["By","Bz","T","A"],D.order(:)==(1:6),ones(size(rank,1),1)];
else
    % Scaling directions at fixed shape, Poisson ratio and mode labels.
    X = [freqstudy.regressionInputs(D,"modes"),log(D.X(:,[1 6 8]))];
    U = [];
end
end
