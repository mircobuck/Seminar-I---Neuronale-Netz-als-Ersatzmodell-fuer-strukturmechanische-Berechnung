function [P,flags] = predictOne(X,F,B,i,seed)
%predictOne Hold out a whole beam, including every one of its six labels.
% B can be evaluated at the query from geometry and material alone.
train = (1:size(X,1))'~=i;
[P,flags] = stepstudy.predictSplit(X(train,:),F(train,:),B(train,:),X(i,:),B(i,:),seed);
end
