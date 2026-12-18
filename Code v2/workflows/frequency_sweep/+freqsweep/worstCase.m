function result = worstCase(out)
%worstCase Check the largest stepped-beam error on one finer 3D mesh.
% Post hoc diagnostic only. This never updates the original reference.
arguments
    out (1,1) string
end
T = readtable(fullfile(out,"confirmation.csv"),'TextType','string');
P = readtable(fullfile(out,"confirmation_predictions.csv"),'TextType','string');
T = T(T.geometry=="stepped",:);
P = P(P.geometry=="stepped" & P.method~="control",:);
[ok,idx] = ismember(P.pair,T.pair);
assert(all(ok))
ref = T{:,"solidHz"+(1:6)};
errors = abs(P{:,"predHz"+(1:6)}./ref(idx,:)-1);
[~,flat] = max(errors,[],'all');
[i,k] = ind2sub(size(errors),flat);
a = idx(i);
x = T{a,4:11};
[beam,mode] = stepstudy.beam(x);
[fine,info] = stepstudy.solid(x,4);
assert(all(isfinite(fine) & fine>0) && info.residual<1e-6)
result = table(repmat(T.pair(a),6,1),(1:6)',mode',beam',ref(a,:)',fine', ...
    100*abs(fine'./ref(a,:)'-1),repmat(info.residual,6,1), ...
    'VariableNames',{'pair','rank','mode1D','beamHz','baseHz','fineHz','changePct','residual'});
writetable(result,fullfile(out,"worst_mesh.csv"))
fprintf('Largest stepped error for %s, seed %d, pair %d, rank %d.\n',P.method(i),P.seed(i),T.pair(a),k)
end
