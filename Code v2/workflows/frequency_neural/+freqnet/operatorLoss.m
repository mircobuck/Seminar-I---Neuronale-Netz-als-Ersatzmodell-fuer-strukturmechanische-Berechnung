function [loss,grad] = operatorLoss(w,X,U,T,width)
%operatorLoss Squared loss per beam, with the ridge penalty of frequency_v1.
n = size(X,1);
[Y,s] = freqnet.operator(w,X,U,width);
e = Y-T;
loss = .5*(sum(e.^2,'all')/n+1e-3*(w'*w));
if nargout<2, return, end
delta = e/n;
dB = reshape(sum(reshape(s.Q,n,6,[]).*delta,2),n,[]);
dV = [s.H,ones(n,1)]'*dB;
dW = s.A'*((dB*s.V(1:end-1,:)').*(1-s.H.^2));
dQ = reshape(reshape(s.B,n,1,[]).*delta,6*n,[]);
dR = U'*(dQ.*(1-s.Q.^2));
grad = [dW(:);dV(:);dR(:);sum(delta,'all')]+1e-3*w;
end
