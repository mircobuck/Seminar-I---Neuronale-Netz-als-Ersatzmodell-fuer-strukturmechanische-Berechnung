function T = curveDesign()
%curveDesign 16 training blocks of 24 and one independent 96-beam holdout.
% Each block is independently stratified, including 8/8/8 step sizes.
X = zeros(480,8);
for block=1:16
    X((block-1)*24+(1:24),:) = stepstudy.design(24,20261211+block);
end
X(385:end,:) = stepstudy.design(96,73196);
assert(size(unique(X,'rows'),1)==480 && size(unique(X(:,1:5),'rows'),1)==480, ...
    'stepstudy:Duplicate','Duplicate geometry in the design.')
T = array2table(X,'VariableNames',{'L_m','b_m','h1_m','r','alpha','E_Pa','nu','rho_kg_m3'});
T = addvars(T,(1:480)','Before',1,'NewVariableNames','beam');
T.h2_m = T.h1_m.*T.r;
T.L1_m = T.L_m.*T.alpha;
T.split = repmat("train",480,1);
T.split(385:end) = "test";
T.block = ceil(T.beam/24);
T.group = discretize(T.r,linspace(.30,.95,4));
assert(isequal(accumarray([T.block(1:384) T.group(1:384)],1),8*ones(16,3)) && ...
    isequal(accumarray(T.group(385:end),1),32*ones(3,1)), ...
    'stepstudy:Strata','Unexpected distribution of step sizes.')
end
