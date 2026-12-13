function metrics=measure(P,F)
assert(isequal(size(P),size(F)) && size(F,2)==6 && all(F>0,'all') && all(isfinite(P),'all'))
E=100*abs(P./F-1);
e=sort(E(:));
metrics=[mean(e),median(e),e(ceil(.95*numel(e))),e(end),mean(abs(P-F),'all'), ...
    nnz(max(E,[],2)<=1),nnz(any(diff(P,1,2)<0,2)),nnz(P<=0)];
end
