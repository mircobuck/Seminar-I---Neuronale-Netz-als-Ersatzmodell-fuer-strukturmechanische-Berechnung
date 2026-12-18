function P = predict(net,D)
%predict Return all six raw frequencies in Hz, without reordering or clipping.
[X,U] = freqnet.inputs(D,net.method);
X = (X(:,net.keep)-net.mu)./net.sd;
if net.method=="deeponet"
    Y = freqnet.operator(net.w,X,U,net.width);
else
    cut = (size(X,2)+1)*net.width;
    W = reshape(net.w(1:cut),[],net.width);
    V = reshape(net.w(cut+1:end),[],6);
    bias = ones(size(X,1),1);
    Y = [tanh([X,bias]*W),bias]*V;
end
P = D.B.*exp(net.offset+Y.*net.scale);
assert(all(isfinite(P),'all'),'freqnet:Predict','Invalid prediction.')
end
