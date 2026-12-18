function [loss,grad] = pinnLoss(w,X,T,width,beta)
%pinnLoss Fit standardized log(f3D/f1D) with a scaling-invariance penalty.
% The final three columns of X are standardized log L, log E and log rho.
% With all dimensionless inputs fixed, the correction is invariant to each.
arguments
    w (:,1) double
    X (:,:) double
    T (:,6) double
    width (1,1) double {mustBeInteger,mustBePositive}
    beta (1,1) double {mustBeNonnegative,mustBeFinite}
end
[n,d] = size(X);
assert(n>0 && d>=3 && size(T,1)==n,'freqnet:Shape','Invalid PINN training dimensions.')
cut = (d+1)*width;
W = reshape(w(1:cut),d+1,width);
V = reshape(w(cut+1:end),width+1,6);
A = [X,ones(n,1)];
H = tanh(A*W);
S = 1-H.^2;
B = [H,ones(n,1)];
err = B*V-T;
ridge = 1e-3;
loss = 0.5*(sum(err.^2,'all')/n+ridge*(w'*w));
U = V(1:width,:);
if nargout>1
    gV = B'*err;
    gH = err*U';
    gW = zeros(size(W));
end
if beta>0
    for j = d-2:d
        % Differentiate the outputs at the training points with respect to X_j.
        tangent = S.*W(j,:);
        residual = tangent*U;
        loss = loss + 0.5*beta*sum(residual.^2,'all')/n;
        if nargout>1
            gV(1:width,:) = gV(1:width,:)+beta*(tangent'*residual);
            gTangent = beta*(residual*U');
            % W enters both directly through row j and indirectly through H.
            gW(j,:) = sum(gTangent.*S,1);
            gH = gH-2*H.*W(j,:).*gTangent;
        end
    end
end
if nargout>1
    gW = gW+A'*(gH.*S);
    grad = [gW(:);gV(:)]/n+ridge*w;
end
end
