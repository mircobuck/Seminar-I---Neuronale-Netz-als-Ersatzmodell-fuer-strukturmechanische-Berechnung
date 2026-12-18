function ids = finalists(R)
%finalists Keep the leaders plus distinct baselines at a longer budget.
ids = R.id(1:5);
for mask = [R.id==1, R.depth==1, R.depth>1, ...
        R.optimizer==["adam","hybrid","lbfgs"],R.activation==["tanh","softplus","silu"]]
    ids(end+1,1) = R.id(find(mask,1)); %#ok<AGROW>
end
ids = unique(ids,'stable');
end
