function [a,q,features,B,mode,family,order,F] = stepExpertData(T)
% Shared holdout, features and 1D mode labels for both expert studies.
a = find(T.split=="train");
q = find(T.split=="test");
assert(isequal(a,(1:384)') && isequal(q,(385:480)') && isequal(T.beam,(1:480)'))
X = T{:,["L_m","b_m","h1_m","r","alpha","E_Pa","nu","rho_kg_m3"]};
[B,mode] = stepstudy.beam(X);
family = erase(mode,digitsPattern);
order = str2double(extract(mode,digitsPattern));
assert(all(ismember(family,["By","Bz","T","A"]),'all') && all(ismember(order,1:3),'all'))
assert(all(order(family=="T")<=2) && all(order(family=="A")==1))
features = [X(:,2:3)./X(:,1),X(:,[4 5 7])];
F = T{:,"solidHz"+(1:6)};
end
