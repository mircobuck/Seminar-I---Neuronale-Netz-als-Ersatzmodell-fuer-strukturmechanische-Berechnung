function P = predict(net,D)
%predict Predict six unsorted frequencies in Hz using frozen preprocessing.
arguments
    net (1,1) struct
    D (1,1) struct
end
c = net.config;
[X,U] = freqsweep.inputs(D,c);
X = (X(:,net.keep)-net.mu)./net.sd;
if c.latent>0
    [~,~,Y] = freqsweep.deeponet(net.w,X,U,[],c);
else
    [~,~,Y] = freqsweep.pinn(net.w,X,[],c);
end
P = D.B.*exp(net.offset+net.scale.*Y);
assert(all(isfinite(P) & P>0,'all'),'freqsweep:Prediction','Invalid prediction.')
end
