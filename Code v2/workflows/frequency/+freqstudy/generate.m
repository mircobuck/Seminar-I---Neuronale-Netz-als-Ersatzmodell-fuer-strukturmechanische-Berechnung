function generate(out,isTest,workers)
% Fixed inputs, read-only reuse of the 16 training blocks. No test solve before freeze.
if isTest
    assert(isfile(fullfile(out,'freeze.complete')),'frequency:TestLocked','Test generation is locked.')
    stem="test";
else
    stem="training";
end
file=fullfile(out,'design.mat');
assert(string(surrogate.study.hash(file))==strtrim(fileread(fullfile(out,'design.sha256'))))
S=load(file); T=S.design((S.design.split~="train")==isTest,:);
cols=["seconds","nodes","freeDofs","volume_m3","relativeResidual","solidHz"+(1:6)];
X=T{:,4:11}; F=nan(height(T),11);
if ~isTest
    F(T.geometry=="stepped",:)=S.source{:,cols};
end
folder=fullfile(out,stem+"_blocks");
if ~isfolder(folder), mkdir(folder); end
todo=find(isnan(F(:,1)));
for j=1:12:numel(todo)
    ids=todo(j:min(j+11,end));
    path=fullfile(folder,sprintf('block_%03d.mat',ceil(j/12)));
    inputs=X(ids,:);
    if isfile(path)
        v=load(path); assert(isequal(v.inputs,inputs)); block=v.block;
    else
        block=zeros(numel(ids),11);
        parfor (i=1:numel(ids),workers)
            t=tic;
            [f,info]=stepstudy.solid(inputs(i,:),3);
            block(i,:)=[toc(t),info.nodes,info.freeDofs,info.volume,info.residual,f];
        end
        save(path+".partial.mat",'inputs','block')
        movefile(path+".partial.mat",path)
    end
    F(ids,:)=block;
    fprintf('%s %d/%d FEM | %.2f s median | residual %.2g\n',stem, ...
        min(j+11,numel(todo)),numel(todo),median(block(:,1)),max(block(:,5)))
end
volume=prod(X(:,1:3),2).*(X(:,5)+(1-X(:,5)).*X(:,4));
assert(all(isfinite(F),'all') && all(F(:,6:11)>0,'all') && all(diff(F(:,6:11),1,2)>=0,'all') ...
    && all(abs(F(:,4)./volume-1)<1e-9) && all(F(:,5)<1e-6),'frequency:FEM','Invalid FEM references.')
[B,mode]=stepstudy.beam(X);
T=[T,array2table(F,'VariableNames',cols),array2table(B,'VariableNames',"beamHz"+(1:6)), ...
    array2table(mode,'VariableNames',"mode1D"+(1:6))];
save(fullfile(out,stem+".mat"),'T')
writetable(T,fullfile(out,stem+".csv"))
writelines(string(surrogate.study.hash(fullfile(out,stem+".mat"))),fullfile(out,stem+".sha256"))
end
