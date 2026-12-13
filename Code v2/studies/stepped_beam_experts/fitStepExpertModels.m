function [P,state] = fitStepExpertModels(X,B,order,family,a,q,F,seed)
% The only supplied 3D labels are for the training beams.
n = numel(a);
Y = log(F./B(a,:));
state.xMean = mean(X(a,:),1);
state.xStd = std(X(a,:),0,1);
state.yMean = mean(Y,1);
state.yStd = std(Y,0,1);
state.train = a;
state.test = q;
X = (X-state.xMean)./state.xStd;
Z = (Y-state.yMean)./state.yStd;
% Baseline predicts six ranks at once. Other models predict one rank per row.
[base,~,state.baseline] = stepstudy.fitStandardizedMlp(X(a,:),Z,X(q,:),seed,12,n);
[U,trainGroup] = modeRows(X(a,:),order(a,:),family(a,:));
[V,testGroup] = modeRows(X(q,:),order(q,:),family(q,:));
[shared,~,state.shared] = stepstudy.fitStandardizedMlp(U,Z(:),V,seed,12,n);
% Fixed routing by the 1D mode only. Columns 6/7 encode orders 2/3.
labels = ["By","Bz","T","A"];
width = [6 6 3 2];
inputs = [7 7 6 5];
special = nan(size(testGroup));
total = 0;
for j = 1:4
    idx = trainGroup==labels(j);
    assert(any(idx),'No training rows for expert %s.',labels(j))
    ask = testGroup==labels(j);
    cols = 1:inputs(j);
    [response,~,net] = stepstudy.fitStandardizedMlp(U(idx,cols),Z(idx), ...
        V(ask,cols),seed+1000*(j-1),width(j),n);
    special(ask) = response;
    total = total+numel(net.W)+numel(net.V);
    state.(labels(j)) = net;
end
assert(total==150 && all(isfinite(special)))
z = cat(3,base,reshape(shared,numel(q),6),reshape(special,numel(q),6));
P = B(q,:).*exp(z.*state.yStd+state.yMean);
assert(all(isfinite(P) & P>0,'all'))
end

function [A,g] = modeRows(X,order,family)
% Same column-major order as Z(:). By and first mode are the reference levels.
g = family(:);
A = [repmat(X,6,1),order(:)==2,order(:)==3,g=="Bz",g=="T",g=="A"];
end
