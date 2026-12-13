function J=jobs()
% One comparison per row. The same row defines the candidate and seed policy
% for tuning, fitting, the freeze manifest and evaluation.
s=stepstudy.curveSplits();
methods=["mlp","rbf","pod_mlp","pod_gpr","gpr"];
variants=["direct","scaled","mf","modes"];
m=[repmat(methods,1,4),"beam","mean","linear","shared","experts"]';
v=[repelem(variants,5),"mf","mf","mf","modes","modes"]';
C=table(m,v,ismember(m,methods),ismember(m,["mlp","pod_mlp","shared","experts"]), ...
    'VariableNames',{'method','variant','tune','stochastic'});
J=C(repmat((1:height(C))',2*numel(s),1),:);
J.geometry=repmat(repelem(["uniform";"stepped"],height(C)),numel(s),1);
J.nTrain=repelem([s.n]',2*height(C));
J.selection=repelem([s.selection]',2*height(C));
J.id=J.geometry+"_"+compose("%03d",J.nTrain)+"_"+J.selection+"_"+J.method+"_"+J.variant;
end
