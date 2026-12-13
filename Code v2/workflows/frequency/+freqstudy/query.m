function P=query(net,X)
% Measured inference includes every quantity required from raw SI parameters.
if net.variant=="mf" || net.variant=="modes"
    D=freqstudy.features(X);
else
    D.X=X;
    if net.variant=="scaled"
        D.base=[X(:,2:3)./X(:,1),X(:,[4 5 7])];
        D.scale=sqrt(X(:,6)./X(:,8))./X(:,1);
    end
end
P=freqstudy.predict(net,D);
end
