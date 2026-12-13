function [X,nContinuous] = regressionInputs(D,variant)
% The six-output models see the mode information for every rank jointly.
% The binary columns are grouped by label and then by frequency rank.
if variant=="direct"
    X = D.X;
else
    X = D.base;
end
nContinuous = size(X,2);
if variant=="modes"
    n = size(X,1);
    family = D.family==reshape(["By","Bz","T","A"],1,1,[]);
    order = D.order==reshape(1:6,1,1,[]);
    X = [X,reshape(family,n,[]),reshape(order,n,[])];
end
end
