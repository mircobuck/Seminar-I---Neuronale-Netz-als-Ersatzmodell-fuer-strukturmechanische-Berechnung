function [K,factor,Z] = gpKernel(A,Q,theta,kernel)
% Rows correspond to A and columns to Q. Empty Q requests training K(A,A).
% factor times the squared scaled difference in coordinate k is the
% derivative with respect to the logarithm of length scale k.
invLength = exp(-theta(1:end-1))';
Z = A.*invLength;
d = sum(Z.^2,2);
if isempty(Q)
    dist2 = max(0,(d+d')-2*(Z*Z'));
    dist2(1:size(A,1)+1:end) = 0;
else
    V = Q.*invLength;
    dist2 = max(0,(d+sum(V.^2,2)')-2*(Z*V'));
end
variance = exp(2*theta(end));
if kernel=="ardmatern52"
    t = sqrt(5*dist2);
    a = variance*exp(-t);
    K = a.*(1+t+t.^2/3);
    if nargout>1, factor = (5/3)*a.*(1+t); end
else
    K = variance*exp(-0.5*dist2);
    if nargout>1, factor = K; end
end
end
