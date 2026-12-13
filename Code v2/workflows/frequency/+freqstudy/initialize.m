function initialize(root,out)
% Pin the old training labels and define ALL future pairs before fitting.
src=fullfile(root,'experiments','stepped_beam_learningcurve');
old=stepstudy.curveReferences(root,src,0,true);
X=old{:,2:9};
lo=[.60 .060 .080 .30 .10 70e9 .25 2700];
hi=[1.2 .100 .140 .95 .90 210e9 .35 8900];
% One independent draw per pair, stratified by step ratio, not six draws.
s=RandStream('mt19937ar','Seed',20270101);
A=rand(s,384,8); A(:,4)=(A(:,4)+repelem((0:2)',128))/3;
A=lo+A.*(hi-lo);
s=RandStream('mt19937ar','Seed',20270102);
pool=lo+rand(s,10000,8).*(hi-lo);
[~,xu]=sort(gap(uniform(pool)));
[~,xs]=sort(gap(pool));
ids=zeros(48,1);
for i=1:24
    ids(2*i-1)=xu(find(~ismember(xu,ids),1));
    ids(2*i)=xs(find(~ismember(xs,ids),1));
end
B=pool(ids,:);
s=RandStream('mt19937ar','Seed',20270103);
C=rand(s,48,8);
for k=1:6
    cols=[1 2 3 6 7 8]; col=cols(k); idx=(k-1)*8+(1:8);
    C(idx,col)=[-.05-.05*rand(s,4,1);1.05+.05*rand(s,4,1)];
end
C=lo+C.*(hi-lo);
Q=[A;B;C];
% Exclude any historic geometry even with different material or step.
history=X(:,1:3);
paths=[dir(fullfile(root,'data_generation','data','modal','design.csv')); ...
    dir(fullfile(root,'experiments','**','modal','design.csv')); ...
    dir(fullfile(root,'experiments','modal*','design.csv')); ...
    dir(fullfile(root,'experiments','modal*','validation_reference','design.csv'))];
for i=1:numel(paths)
    t=readtable(fullfile(paths(i).folder,paths(i).name));
    history=[history;t{:,{'L_m','b_m','h_m'}}]; %#ok<AGROW>
end
rounded=round(Q(:,1:3),11);
assert(~any(ismember(rounded,round(history,11),'rows')) && size(unique(rounded,'rows'),1)==480)
assert(size(unique(round(X(1:384,1:3),11),'rows'),1)==384)
U=[X(1:384,:);Q];
split=[repmat("train",384,1);repmat("main",384,1);repmat("gap",48,1);repmat("extra",48,1)];
pair=[(1:384)';(10001:10480)'];
group=discretize(U(:,4),linspace(.30,.95,4));
assert(isequal(accumarray(group(split=="main"),1),[128;128;128]))
H=table(pair,split,group);
D=[H,array2table(U,'VariableNames',old.Properties.VariableNames(2:9))];
D.geometry=repmat("stepped",height(D),1);
V=D; V.geometry(:)="uniform"; V{:,4:11}=uniform(U);
design=[V;D];
source=old(1:384,:);
save(fullfile(out,'design.mat'),'design','source')
writetable(design,fullfile(out,'design.csv'))
folds=freqstudy.folds(source.group);
writetable(folds,fullfile(out,'folds.csv'))
writelines(string(surrogate.study.hash(fullfile(out,'design.mat'))),fullfile(out,'design.sha256'))
fprintf('384 training pairs. Test design 384 + 48 + 48 pairs. No test FEM labels.\n')
end
function X=uniform(X)
X(:,4)=1; X(:,5)=.5;
end
function z=gap(X)
B=stepstudy.beam(X); z=min(diff(B,1,2)./B(:,1:end-1),[],2);
end
