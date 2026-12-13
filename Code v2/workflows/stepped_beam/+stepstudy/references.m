function T = references(outDir)
%references Compute the 24 high-fidelity solutions with a frozen design.
X = stepstudy.design();
n = size(X,1);
T = array2table(X,'VariableNames',{'L_m','b_m','h1_m','r','alpha','E_Pa','nu','rho_kg_m3'});
T = addvars(T,(1:n)','Before',1,'NewVariableNames','beam');
T.h2_m = T.h1_m.*T.r;
T.L1_m = T.L_m.*T.alpha;
F = zeros(n,6);
T.seconds = zeros(n,1);
T.nodes = zeros(n,1);
T.freeDofs = zeros(n,1);
T.volume_m3 = zeros(n,1);
T.relativeResidual = zeros(n,1);
for i=1:n
    start = tic;
    [F(i,:),info] = stepstudy.solid(X(i,:),3);
    T.seconds(i) = toc(start);
    T.nodes(i) = info.nodes;
    T.freeDofs(i) = info.freeDofs;
    T.volume_m3(i) = info.volume;
    T.relativeResidual(i) = info.residual;
    fprintf('3D %02d/%d | %d DOFs | %.2f s | f1 %.3f Hz | f6 %.3f Hz\n', ...
        i,n,info.freeDofs,T.seconds(i),F(i,1),F(i,6))
end
T = [T,array2table(F,'VariableNames',"solidHz"+(1:6))];
if ~isfolder(outDir), mkdir(outDir), end
writetable(T,fullfile(outDir,'references.csv'))
end
