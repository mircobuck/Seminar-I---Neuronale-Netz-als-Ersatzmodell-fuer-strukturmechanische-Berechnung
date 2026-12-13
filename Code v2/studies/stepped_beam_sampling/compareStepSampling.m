function compareStepSampling(study)
% Same training, test and scoring procedure for both sampling experiments.
arguments
    study (1,1) string {mustBeMember(study,["sampling","kmedoids"])}
end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
oldRng = rng;
restoreRng = onCleanup(@() rng(oldRng));
addpath(root,fullfile(root,'workflows','stepped_beam'),'-begin')
source = fullfile(root,'experiments','stepped_beam_learningcurve');
out = fullfile(root,'experiments',"stepped_beam_"+study);
T = stepstudy.curveReferences(root,source,0,true);
prev = maxNumCompThreads(1);
restoreThreads = onCleanup(@() maxNumCompThreads(prev));
pool = find(T.split=="train");
q = find(T.split=="test");
assert(isequal(pool,(1:384)') && isequal(q,(385:480)') && isequal(T.beam,(1:480)'))
X = T{:,["L_m","b_m","h1_m","r","alpha","E_Pa","nu","rho_kg_m3"]};
features = [X(:,2:3)./X(:,1),X(:,[4 5 7])];
% Construct all subsets without reference frequencies or test inputs.
ids = makeSubsets(features(pool,:),T.group(pool),study);
B = stepstudy.beam(X);
F = T{:,"solidHz"+(1:6)};
seeds = 42:44;
nRuns = numel(seeds)*height(ids);
freq = zeros(numel(q),6,nRuns);
runs = ids(repelem((1:height(ids))',numel(seeds)),["design","draw","nTrain"]);
runs.seed = repmat(seeds',height(ids),1);
runs.flag = zeros(nRuns,1);
k = 0;
for i = 1:height(ids)
    a = ids.beam{i};
    center = mean(features(a,:),1);
    spread = std(features(a,:),0,1);
    A = (features(a,:)-center)./spread;
    Q = (features(q,:)-center)./spread;
    Y = log(F(a,:)./B(a,:));
    for seed = seeds
        k = k+1;
        [delta,flag] = stepstudy.mlp(A,Y,Q,seed);
        runs.flag(k) = flag;
        freq(:,:,k) = B(q,:).*exp(delta);
    end
    if i==height(ids) || ids.draw(i)~=ids.draw(i+1)
        fprintf('Draw %d complete: %d / %d fits\n',ids.draw(i),k,nRuns)
    end
end
assert(k==nRuns && all(isfinite(freq) & freq>0,'all'))
% Score each fit on the same 96 beams, in rank order, after all training.
solidHz = F(q,:);
group = T.group(q);
E = 100*abs(freq./solidHz-1);
for k = 1:nRuns
    e = E(:,:,k);
    s = surrogate.study.summarizeErrors(e);
    runs.mapePct(k) = s.mean;
    runs.p95Pct(k) = s.p95;
    runs.maxPct(k) = s.maximum;
    runs.allSixWithin1Pct(k) = nnz(max(e,[],2)<=1);
    runs.strongPct(k) = mean(e(group==1,:),'all');
    runs.mediumPct(k) = mean(e(group==2,:),'all');
    runs.weakPct(k) = mean(e(group==3,:),'all');
end
metrics = ["mapePct","p95Pct","allSixWithin1Pct","strongPct","mediumPct","weakPct"];
draws = groupsummary(runs,["design","draw"],"mean",metrics);
draws = renamevars(draws,"mean_"+metrics,metrics);
assert(all(draws.GroupCount==3))
results = groupsummary(draws,"design","mean",metrics);
scatter = groupsummary(draws,"design","std","mapePct");
peaks = groupsummary(runs,"design","max","maxPct");
results = join(join(results,scatter(:,["design","std_mapePct"])),peaks(:,["design","max_maxPct"]));
results = sortrows(results,"mean_mapePct");
disp(results)
fprintf('%d fits at iteration or evaluation limit.\n',nnz(runs.flag==0))
if ~isfolder(out), mkdir(out), end
training = ids(repelem((1:height(ids))',ids.nTrain),["design","draw"]);
training.beam = vertcat(ids.beam{:});
training.group = T.group(training.beam);
writetable(training,fullfile(out,'training_ids.csv'))
writetable(runs,fullfile(out,'by_run.csv'))
writetable(draws,fullfile(out,'by_draw.csv'))
writetable(results,fullfile(out,'summary.csv'))
% freq(:,:,k) belongs to line k of by_run.csv, excluding the header.
save(fullfile(out,'predictions.mat'),'freq','solidHz','q','group')
end

function ids = makeSubsets(features,group,study)
% Only the distance metric uses the full candidate input ranges.
scaled = rescale(features,'InputMin',min(features,[],1),'InputMax',max(features,[],1));
if study=="kmedoids"
    names = "KMedoids96";
    sizes = 96;
else
    D = pdist2(scaled,scaled,'squaredeuclidean');
    names = ["Random96";"Balanced96";"Maximin96";"Strong96";"Random192"];
    sizes = [96;96;96;96;192];
end
n = numel(names);
draws = 12;
ids = table(repmat(names,draws,1),repelem((1:draws)',n), ...
    repmat(sizes,draws,1),cell(draws*n,1), ...
    'VariableNames',{'design','draw','nTrain','beam'});
for draw = 1:draws
    stream = RandStream('mt19937ar','Seed',20261200+draw);
    order = randperm(stream,numel(group))';
    strong = order(group(order)==1);
    medium = order(group(order)==2);
    weak = order(group(order)==3);
    equal = [strong(1:32);medium(1:32);weak(1:32)];
    if study=="kmedoids"
        block = {stratifiedMedoids(scaled,group,equal)};
    else
        heavy = [strong(1:48);medium(1:24);weak(1:24)];
        space = maximin(D,group,order(1));
        block = {order(1:96);equal;space;heavy;order(1:192)};
    end
    for j = 1:n
        row = n*(draw-1)+j;
        selected = sort(block{j});
        assert(numel(unique(selected))==ids.nTrain(row))
        ids.beam{row} = selected;
    end
end
end

function selected = stratifiedMedoids(X,group,initial)
% Start PAM from the matching Balanced96 drawing within each stratum.
selected = zeros(32,3);
for g = 1:3
    pool = find(group==g);
    start = initial(group(initial)==g);
    [~,~,~,~,idx] = kmedoids(X(pool,:),32,'Algorithm','pam', ...
        'Start',X(start,:),'Distance','euclidean','Replicates',1);
    selected(:,g) = pool(idx);
end
selected = selected(:);
end

function selected = maximin(D,group,first)
% Farthest point from the existing set, subject to equal group sizes.
remaining = [32;32;32];
selected = zeros(sum(remaining),1);
distance = inf(size(group));
next = first;
for k = 1:numel(selected)
    selected(k) = next;
    remaining(group(next)) = remaining(group(next))-1;
    distance = min(distance,D(:,next));
    distance(next) = -inf;
    distance(remaining(group)==0) = -inf;
    [~,next] = max(distance);
end
assert(all(remaining==0))
end
