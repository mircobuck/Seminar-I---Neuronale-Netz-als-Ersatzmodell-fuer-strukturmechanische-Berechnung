function [prediction,flag] = mlp(A,Y,query,seed)
%mlp Original 12-unit model with training-only target standardization.
mu = mean(Y);
sigma = std(Y);
sigma(sigma==0) = 1;
[z,flag] = stepstudy.fitStandardizedMlp(A,(Y-mu)./sigma,query,seed,12,size(A,1));
prediction = z.*sigma+mu;
end
