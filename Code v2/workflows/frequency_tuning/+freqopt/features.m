function [X,U] = features(D,c)
%features Input channels and query rows, no 3D labels.
if c.latent==0
    [X,U] = freqnet.inputs(D,"pinn");
else
    [X,U] = freqnet.inputs(D,"deeponet");
    if c.query=="rank", U = U(:,[1:6,end]); end
    if c.query=="family", U = U(:,7:end); end
end
end
