function checks = checkReferences(T,root,outDir)
%checkReferences Cross-checks only. None of these solutions enters training.
X = T{:,2:9};
F = T{:,cellstr("solidHz"+(1:6))};
[~,order] = sort(X(:,4));
indices = order([1 12 24]);
checks = table;
for k=1:numel(indices)
    i = indices(k);
    [fine,info] = stepstudy.solid(X(i,:),5);
    row = comparison("refined",i,T.nodes(i),info.nodes,F(i,:),fine);
    disp(row(:,1:5))
    checks = [checks;row]; %#ok<AGROW>
end
% Same nonuniform geometry in a different element formulation and mesher.
i = indices(2);
[pde,nodes] = stepstudy.pdeCheck(X(i,:),F(i,end));
row = comparison("tetrahedra",i,T.nodes(i),nodes,F(i,:),pde);
disp(row(:,1:5))
checks = [checks;row];
% No step. The three independent tetrahedral solutions are existing data.
data = surrogate.loadDataset(fullfile(root,'data_generation','data','modal','train.mat'));
for i=1:3
    x = data.inputParameters(i,:);
    [constant,info] = stepstudy.solid([x(1:3) 1 .5 x(4:6)],3);
    row = comparison("constant",i,info.nodes,NaN,constant,data.frequencyHz(i,:));
    checks = [checks;row]; %#ok<AGROW>
end
writetable(checks,fullfile(outDir,'checks.csv'))
disp(checks(:,1:5))
end

function row = comparison(kind,idx,nodes1,nodes2,base,control)
errorPct = 100*abs(base./control-1);
row = table(kind,idx,nodes1,nodes2,max(errorPct),'VariableNames', ...
    {'check','rowIndex','nodes','controlNodes','maxDiffPct'});
row = [row,array2table([base,control,errorPct],'VariableNames', ...
    ["baseHz"+(1:6),"controlHz"+(1:6),"diffPct"+(1:6)])];
end
