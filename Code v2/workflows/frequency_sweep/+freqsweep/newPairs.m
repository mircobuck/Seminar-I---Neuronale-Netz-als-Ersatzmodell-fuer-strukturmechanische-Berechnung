function pairs = newPairs(base)
%newPairs Independent stratified sample at the original training bounds.
arguments
    base (1,1) string
end
lo = [.60 .060 .080 .30 .10 70e9 .25 2700];
hi = [1.2 .100 .140 .95 .90 210e9 .35 8900];
stream = RandStream('mt19937ar','Seed',2026121701);
n = 384;
group = repelem((1:3)',n/3);
R = rand(stream,n,8);
R(:,4) = (R(:,4)+group-1)/3;
X = lo+R.*(hi-lo);
U = X;
U(:,4:5) = repmat([1 .5],n,1);
old = readtable(fullfile(base,"design.csv"));
pilot = readtable(fullfile(fileparts(base),"frequency_neural_v1","fresh.csv"));
history = [old{:,4:6};pilot{:,3:5}];
keys = round(X(:,1:3),11);
assert(~any(ismember(keys,round(history,11),'rows')) && height(unique(keys,'rows'))==n)
pairs = [table(repmat((20001:20000+n)',2,1),repmat(group,2,1),repelem(["uniform";"stepped"],n), ...
    'VariableNames',{'pair','group','geometry'}), ...
    array2table([U;X],'VariableNames',old.Properties.VariableNames(4:11))];
end
