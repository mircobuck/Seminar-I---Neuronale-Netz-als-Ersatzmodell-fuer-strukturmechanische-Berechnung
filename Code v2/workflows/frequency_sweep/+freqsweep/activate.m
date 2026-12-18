function [H,d,dd] = activate(Z,name)
%activate Smooth hidden functions with first and second derivatives.
switch name
    case "tanh"
        H = tanh(Z);
        if nargout>1, d = 1-H.^2; end
        if nargout>2, dd = -2*H.*d; end
    case "silu"
        s = 1./(1+exp(-Z));
        H = Z.*s;
        if nargout>1
            q = s.*(1-s);
            d = s+Z.*q;
        end
        if nargout>2, dd = q.*(2+Z.*(1-2*s)); end
    case "softplus"
        H = max(Z,0)+log1p(exp(-abs(Z)));
        if nargout>1, d = 1./(1+exp(-Z)); end
        if nargout>2, dd = d.*(1-d); end
    otherwise
        error('freqsweep:Activation','Unknown hidden function.')
end
end
