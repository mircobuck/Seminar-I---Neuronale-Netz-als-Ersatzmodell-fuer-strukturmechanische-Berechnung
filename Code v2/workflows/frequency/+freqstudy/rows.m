function A=rows(D,idx)
A=structfun(@(x)x(idx,:),D,'UniformOutput',false);
end
