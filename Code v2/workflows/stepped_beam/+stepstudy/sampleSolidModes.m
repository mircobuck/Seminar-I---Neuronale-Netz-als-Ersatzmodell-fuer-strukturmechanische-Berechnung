function modes = sampleSolidModes(U,id1,id2,x1,x2,y,z1,z2)
%sampleSolidModes Compare sorted Q2 displacements on mesh-independent points.
% U(node,component,rank) includes the constrained DOFs. Sample each segment
% separately to account for the abrupt change in area. The volume weights
% are equivalent to mass weights here because density is spatially constant.
a = sampleBlock(U,id1,0,x1,y,z1);
b = sampleBlock(U,id2,x1(end),x2,y,z2);
modes.xyz = [a.xyz;b.xyz];                 % physical coordinates in metres
modes.normalized = [a.normalized;b.normalized]; % x/L, y/b, z/h(x)
modes.normalized(:,1) = modes.xyz(:,1)/(x1(end)+x2(end));
modes.weight = [a.weight;b.weight];        % volume quadrature, m^3
modes.U = cat(1,a.U,b.U);                  % sample x component x rank
power = reshape(sum(modes.weight.*sum(modes.U.^2,2),1),6,1);
modes.labels = ["By","Bz","T","A"];
modes.fraction = (a.energy+b.energy)./power; % rank x rigid section pattern
% The remainder includes bending rotations, warping and local deformation.
assert(all(isfinite(modes.fraction),'all') && all(sum(modes.fraction,2)<=1+1e-10), ...
    'stepstudy:Polarization','Invalid sampled displacement energy.')
[modes.dominance,idx] = max(modes.fraction,[],2);
modes.family = reshape(modes.labels(idx),[],1);
end

function part = sampleBlock(U,id,origin,x,y,z)
% 8 equal axial panels per segment with 3 Gauss points each. Section
% integration uses 5 x 5 Gauss points. No point lies on a shoulder.
s = [-sqrt(3/5);0;sqrt(3/5)];
u = reshape(((s+1)/2+(0:7))/8,[],1);
wu = repmat([5;8;5]/144,8,1);
v = [-.906179845938664;-.538469310105683;0;.538469310105683;.906179845938664]/2;
wv = [.236926885056189;.478628670499366;.568888888888889;.478628670499366;.236926885056189]/2;
b = y(end)-y(1);
h = z(end)-z(1);
L = x(end)-x(1);
[X,Y,Z] = ndgrid(u,v,v);
part.normalized = [X(:),Y(:),Z(:)];
part.xyz = part.normalized.*[L,b,h]+[origin,0,0];
wx = wu*(L*b*h);
wSection = kron(wv,wv);
part.weight = kron(wSection,wx);
P = kron(basis(z,h*v),kron(basis(y,b*v),basis(x,L*u)));
part.U = reshape(P*reshape(U(id(:),:,:),numel(id),[]),[],3,6);

% Orthogonal projections on rigid section translations and twist about x.
% For twist the section displacement has components (0,-z,y)*theta.
q = reshape(part.U,numel(u),numel(wSection),3,6);
w = wSection.';
yc = reshape(b*Y(1,:,:),1,[]);
zc = reshape(h*Z(1,:,:),1,[]);
meanU = sum(w.*q,2);
moment = sum(w.*(yc.*q(:,:,3,:)-zc.*q(:,:,2,:)),2);
polar = sum(w.*(yc.^2+zc.^2));
translation = reshape(sum(wx.*meanU.^2,1),3,6).';
twist = reshape(sum(wx.*moment.^2,1),6,1)/polar;
part.energy = [translation(:,2:3),twist,translation(:,1)];
end

function P = basis(grid,query)
% Evaluate the quadratic FE shape functions at each requested coordinate.
grid = grid(:);
k = discretize(query,grid);
t = (query-grid(k))./(grid(k+1)-grid(k));
n = numel(t);
P = sparse(repmat((1:n)',3,1),[2*k-1;2*k;2*k+1], ...
    [(1-t).*(1-2*t);4*t.*(1-t);t.*(2*t-1)],n,2*numel(grid)-1);
end
