function [X,U] = inputs(D,c)
%inputs Profile and local mode features. No 3D information is used here.
if c.latent==0
    [X,U] = freqnet.inputs(D,"pinn");
else
    [X,U] = freqnet.inputs(D,"deeponet");
    if c.query=="rank", U = U(:,[1:6,end]); end
    if c.query=="family", U = U(:,7:end); end
end
end
