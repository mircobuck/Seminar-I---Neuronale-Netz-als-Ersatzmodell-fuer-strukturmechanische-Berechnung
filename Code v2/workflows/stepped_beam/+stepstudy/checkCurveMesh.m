function checks = checkCurveMesh(T,out)
%checkCurveMesh Post-evaluation sensitivity check only, no retraining.
% First test beam of each step-size group and the largest error at N=384.
P = readtable(fullfile(out,'predictions.csv'));
P = P(P.nTrain==384,:);
[~,worst] = max(abs(P.MultiFidelityMLPHz./P.solidHz-1));
ids = arrayfun(@(g) find(T.split=="test" & T.group==g,1),1:3);
ids = unique([ids,P.beam(worst)],'stable');
rows = cell(numel(ids),1);
for k=1:numel(ids)
    i = ids(k);
    [fine,info] = stepstudy.solid(T{i,2:9},5);
    base = T{i,cellstr("solidHz"+(1:6))};
    diffPct = 100*abs(base./fine-1);
    row = table(i,T.nodes(i),info.nodes,max(diffPct),info.residual, ...
        'VariableNames',{'beam','nodes','fineNodes','maxDiffPct','relativeResidual'});
    rows{k} = [row,array2table([base fine diffPct],'VariableNames', ...
        ["baseHz"+(1:6),"fineHz"+(1:6),"diffPct"+(1:6)])];
end
checks = vertcat(rows{:});
writetable(checks,fullfile(out,'mesh_checks.csv'))
disp(checks(:,1:5))
end
