function [frequencyHz,info,modes] = solid(x,divisor)
%solid 3D linear elasticity of two conforming blocks with a centered step.
% Columns: L [m], b [m], h1 [m], h2/h1, L1/L, E [Pa], nu, rho [kg/m^3].
% Continuous 27-node quadratic bricks, exact integration, consistent mass.
% Optional modes samples the six sorted modes for mesh comparison only.
arguments
    x (1,8) double {mustBeReal,mustBeFinite}
    divisor (1,1) double {mustBeInteger,mustBePositive} = 3
end
stepstudy.validateBeams(x)
L = x(1); b = x(2); h1 = x(3); h2 = h1*x(4); a = L*x(5);
E = x(6); nu = x(7); rho = x(8);
mu = E/(2*(1+nu));
lambda = 2*mu*nu/(1-2*nu);

% Common y and central z grids ensure an exact tie of all interface nodes.
target = min(b,h1)/divisor;
y = linspace(-b/2,b/2,ceil(b/target-1e-10)+1);
z2 = linspace(-h2/2,h2/2,max(2,ceil(h2/target-1e-10))+1);
overhang = ceil((h1-h2)/(2*target));
edge = linspace(-h1/2,-h2/2,overhang+1);
z1 = [edge(1:end-1),z2,-fliplr(edge(1:end-1))];
x1 = axialGrid(a,target,true);
x2 = axialGrid(L-a,target,false);
[K1,M1,sz1] = block(x1,y,z1,lambda,mu,rho);
[K2,M2,sz2] = block(x2,y,z2,lambda,mu,rho);

n1 = prod(sz1);
id1 = reshape(1:n1,sz1);
id2 = zeros(sz2);
id2(1,:,:) = id1(end,:,2*overhang+(1:sz2(3)));
added = (sz2(1)-1)*sz2(2)*sz2(3);
id2(2:end,:,:) = reshape(n1+(1:added),sz2-[1 0 0]);
n = n1+added;
P1 = kron(speye(3),sparse((1:n1)',id1(:),1,n1,n));
P2 = kron(speye(3),sparse((1:numel(id2))',id2(:),1,numel(id2),n));
K = P1'*K1*P1 + P2'*K2*P2;
M = P1'*M1*P1 + P2'*M2*P2;
volume = full(sum(M(1:n,1:n),'all'))/rho;
assert(abs(volume/(b*(a*h1+(L-a)*h2))-1)<1e-10,'stepstudy:Volume','Incorrect mass.')

% Fixed end at x=0, all other surfaces traction-free.
fixed = id1(1,:,:);
free = true(3*n,1);
free(fixed(:)+(0:2)*n) = false;
K = K(free,free);
M = M(free,free);
% Use a fixed start vector without changing the caller's random stream.
stream = RandStream('mt19937ar','Seed',101);
[V,D,flag] = eigs(K,M,6,0,'StartVector',randn(stream,size(K,1),1),'Tolerance',1e-10);
d = diag(D);
assert(flag==0 && isreal(d) && all(isfinite(d) & d>0), ...
    'stepstudy:Modes','3D modal analysis failed.')
frequencyHz = sqrt(sort(d))'/(2*pi);
rhs = M*V*D;
relResidual = max(vecnorm(K*V-rhs)./vecnorm(rhs));
info = struct('nodes',n,'freeDofs',nnz(free),'volume',volume,'residual',relResidual);
if nargout>2
    [~,order] = sort(d);
    U = zeros(3*n,6);
    U(free,:) = V(:,order);
    modes = stepstudy.sampleSolidModes(reshape(U,n,3,6),id1,id2,x1,x2,y,z1,z2);
end
end

function grid = axialGrid(len,target,refineEnd)
% Split the elements next to the clamp and the two sides of the step.
n = max(2,ceil(len/target));
grid = linspace(0,len,n+1);
grid = [0,len/(4*n),grid(2:end)];
if refineEnd
    grid = [grid(1:end-1),len-len/(4*n),len];
end
end

function [K,M,sz] = block(x,y,z,lambda,mu,rho)
% Assemble the 3D isotropic strain energy by tensor products, x fastest.
[mx,hx,gx] = lineMatrices(x);
[my,hy,gy] = lineMatrices(y);
[mz,hz,gz] = lineMatrices(z);
sz = [size(mx,1),size(my,1),size(mz,1)];
tensor = @(a,b,c) kron(c,kron(b,a));
xx = tensor(hx,my,mz);
yy = tensor(mx,hy,mz);
zz = tensor(mx,my,hz);
xy = tensor(gx',gy,mz);
xz = tensor(gx',my,gz);
yz = tensor(mx,gy',gz);
S = mu*(xx+yy+zz);
xy = lambda*xy + mu*xy';
xz = lambda*xz + mu*xz';
yz = lambda*yz + mu*yz';
K = [S+(lambda+mu)*xx,xy,xz; ...
     xy',S+(lambda+mu)*yy,yz; ...
     xz',yz',S+(lambda+mu)*zz];
M = kron(speye(3),rho*tensor(mx,my,mz));
end

function [M,H,G] = lineMatrices(grid)
% Exact integrals of N_i*N_j, N_i'*N_j' and N_i*N_j' for Q2 shape functions.
n = 2*numel(grid)-1;
M = zeros(n); H = zeros(n); G = zeros(n);
for e = 1:numel(grid)-1
    j = 2*e-1:2*e+1;
    h = grid(e+1)-grid(e);
    M(j,j) = M(j,j) + h/30*[4 2 -1; 2 16 2; -1 2 4];
    H(j,j) = H(j,j) + [7 -8 1; -8 16 -8; 1 -8 7]/(3*h);
    G(j,j) = G(j,j) + [-3 4 -1; -4 0 4; 1 -4 3]/6;
end
M = sparse(M); H = sparse(H); G = sparse(G);
end
