function splits = curveSplits()
%curveSplits Four nested sequences. Through N=96 they are pairwise disjoint.
% At N=192 every training beam is used twice. The full set is fitted once.
sizes = [24 48 96 192 384];
splits = struct('n',{},'selection',{},'train',{},'test',{});
for n=sizes
    for j=1:4
        if n==384 && j>1, break, end
        first = 96*(j-1);
        k = numel(splits)+1;
        splits(k).n = n;
        splits(k).selection = j;
        splits(k).train = sort(mod(first+(0:n-1),384)+1)';
        splits(k).test = (385:480)';
    end
end
end
