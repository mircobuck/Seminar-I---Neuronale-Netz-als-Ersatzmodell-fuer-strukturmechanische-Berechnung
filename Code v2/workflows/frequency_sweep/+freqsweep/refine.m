function extra = refine(C,R)
%refine Explore two promising scales of complexity without test feedback.
% One anchor from the top overall and one from the other depth class.
anchors = [1;find((R.depth==1)~=(R.depth(1)==1),1)];
parts = cell(2,1);
for i = 1:2
    best = R(anchors(i),C.Properties.VariableNames);
    trial = repmat(best,16,1);
    trial.ridge(1:4) = [1e-5;1e-4;1e-3;1e-2];
    trial.width(5:7) = [16;96;128];
    trial.optimizer(8:10) = ["lbfgs";"adam";"hybrid"];
    trial.rate(8:10) = [0;.003;.003];
    if best.latent>0
        trial.latent(11:13) = [4;16;32];
        trial.query(14:16) = ["local";"rank";"family"];
    else
        trial.beta(11:16) = [.01;.1;1;10;100;1];
        trial.ridge(16) = 1e-4;
    end
    parts{i} = trial;
end
pool = vertcat(parts{:});
[~,ix] = unique(pool(:,2:end),'rows','stable');
pool = pool(ix,:);
extra = pool(~ismember(pool(:,2:end),C(:,2:end),'rows'),:);
extra.id = height(C)+(1:height(extra))';
end
