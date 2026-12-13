function D = features(X)
% Geometry-only quantities. All fields can be indexed by beam, including
% the six 1D mode labels. No statistics depend on the other beams.
[B,mode] = stepstudy.beam(X);
D.X = X;
D.B = B;
D.mode = mode;
D.base = [X(:,2:3)./X(:,1),X(:,[4 5 7])];
D.scale = sqrt(X(:,6)./X(:,8))./X(:,1);
D.family = erase(mode,digitsPattern);
D.order = str2double(extract(mode,digitsPattern));
end
