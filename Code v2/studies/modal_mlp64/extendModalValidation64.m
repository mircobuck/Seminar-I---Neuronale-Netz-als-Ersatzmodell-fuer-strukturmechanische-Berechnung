function extendModalValidation64(out)
% Extend the original twelve modal validation cases to 64 without changing other splits.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root); setupProject;
source = fullfile(root,'data_generation','data','modal');
original = load(fullfile(source,'val.mat'),'D');
D = original.D;
assert(numel(D.id)==12 && string(D.split)=="val");
design = readtable(fullfile(source,'design.csv'),TextType="string");
contract = surrogate.contract("modal");
names = cellstr(contract.parameterNames);
cfg = jsondecode(fileread(fullfile(root,'data_generation','configs','data_generation_v1.json')));
n = 64-numel(D.id);
seed = 20261206;
stream = RandStream('mt19937ar','Seed',seed);
unit = zeros(n,numel(names));
for j=1:numel(names)
    unit(:,j) = (randperm(stream,n)'-1+rand(stream,n,1))/n;
end
lo = cfg.modal.lower(:)'; hi = cfg.modal.upper(:)';
X = lo + unit.*(hi-lo);
ids = max(design.id)+(1:n)';
assert(~any(ismember(X,design{:,names},'rows')) && size(unique(X,'rows'),1)==n);
folder = fullfile(out,'validation_reference');
if ~isfolder(folder), mkdir(folder); end
fem = struct('meshDivisor',cfg.modal.meshDivisor,'geometricOrder',"quadratic");
modalstudy.artifact(fullfile(folder,'design_plan.mat'),struct('ids',ids,'X',X,'seed',seed,'fem',fem));
newRows = array2table(X,VariableNames=names);
newRows.id = ids; newRows.split = repmat("val",n,1);
[found,oldRows] = ismember(D.id,design.id);
assert(all(found) && all(design.split(oldRows)=="val"));
writetable([design(oldRows,:);newRows(:,design.Properties.VariableNames)],fullfile(folder,'design.csv'));
F = zeros(n,6); seconds = zeros(n,1);
for k=1:n
    file = fullfile(folder,'cases',sprintf('case_%d.mat',ids(k)));
    if isfile(file)
        value = modalstudy.artifact(file);
    else
        value = solve_modal_case(X(k,:),fem);
        modalstudy.artifact(file,value);
    end
    assert(isequal(value.parameters,X(k,:)) && value.meshDivisor==fem.meshDivisor);
    F(k,:) = value.frequencyHz; seconds(k) = value.seconds;
    fprintf('FEM %d/%d: case %d, %.2f s\n',k,n,ids(k),seconds(k));
end
D.id = [D.id(:);ids]; D.X = [D.X;X]; D.frequencyHz = [D.frequencyHz;F];
D.seconds = [D.seconds(:);seconds];
combined = fullfile(folder,'val.mat');
tmp = [tempname(folder),'.mat']; save(tmp,'D','-v7.3'); movefile(tmp,combined,'f');
val = surrogate.loadDataset(combined);
surrogate.validateTrainingSplits(surrogate.loadDataset(fullfile(source,'train.mat')),val);
test = design(design.split=="test",:);
assert(numel(val.caseIds)==64 && height(test)==64 && isempty(intersect(test.id,val.caseIds)) && ...
    ~any(ismember(test{:,names},val.inputParameters,'rows')));
fprintf('64 unique validation cases: %.2f s for 52 new FEM solves.\n',sum(seconds));
end
