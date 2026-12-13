function C = pairedControl(T,outDir)
%pairedControl Same 24 parameter sets without a step, never used for fitting.
X = T{:,2:9};
stepped = 100*abs(stepstudy.beam(X)./T{:,cellstr("solidHz"+(1:6))}-1);
X(:,4) = 1;
base = stepstudy.beam(X);
F = zeros(size(base));
seconds = zeros(height(T),1);
for i=1:height(T)
    timer = tic;
    F(i,:) = stepstudy.solid(X(i,:),3);
    seconds(i) = toc(timer);
    fprintf('Uniform control %02d | %.2f s\n',i,seconds(i))
end
uniform = 100*abs(base./F-1);
C = table(T.beam,seconds,mean(uniform,2),mean(stepped,2),'VariableNames', ...
    {'beam','seconds','uniformPct','steppedPct'});
C = [C,array2table([F,base,uniform,stepped],'VariableNames', ...
    ["uniformSolidHz"+(1:6),"uniformBeamHz"+(1:6),"uniformPct"+(1:6),"steppedPct"+(1:6)])];
writetable(C,fullfile(outDir,'paired_control.csv'))
fprintf('Uniform %.4f %% | stepped %.4f %% | stepped worse on %d / %d\n', ...
    mean(C.uniformPct),mean(C.steppedPct),nnz(C.steppedPct>C.uniformPct),height(T))
end
