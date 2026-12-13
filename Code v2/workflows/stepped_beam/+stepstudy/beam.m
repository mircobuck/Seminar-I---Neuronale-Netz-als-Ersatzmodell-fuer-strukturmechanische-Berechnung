function [F,family,spectra] = beam(X,p)
%beam Frequencies of a centered two-segment beam, in Hz.
% X rows: L [m], b [m], h1 [m], h2/h1, L1/L, E [Pa], nu, rho [kg/m^3].
% Timoshenko bending in y and z, Saint-Venant torsion, and axial motion.
% Piecewise Ritz fields in x/L are continuous at the change in height.
arguments
    X (:,8) double {mustBeReal,mustBeFinite}
    p (1,1) double {mustBeInteger,mustBeGreaterThanOrEqual(p,6)} = 12
end
stepstudy.validateBeams(X)
% Integrate shifted orthonormal Legendre polynomials from the local origin.
% This fixes all fields at the clamp. Only the constant derivative has a
% nonzero integral over a whole segment, so V2 inherits V1(1) exactly.
B = zeros(p+1,p);
B(1,1) = .5;
for j=0:p-1
    B(j+2,j+1) = 1/(2*sqrt((2*j+1)*(2*j+3)));
    if j>0
        B(j,j+1) = -1/(2*sqrt((2*j+1)*(2*j-1)));
    end
end
D = [eye(p);zeros(1,p)];
O = zeros(size(B));
V1 = [B O]; V2 = [O B]; V2(1,1) = 1;
D1 = [D O]; D2 = [O D];
Q1 = V1'*V1; Q2 = V2'*V2;
H1 = D1'*D1; H2 = D2'*D2;
C1 = D1'*V1; C2 = D2'*V2;
spectra = zeros(size(X,1),24);
for i=1:size(X,1)
    L = X(i,1); b = X(i,2); h = X(i,3); r = X(i,4); a = X(i,5);
    g = 1/(2*(1+X(i,7))); % shear modulus / Young's modulus
    s = (5/6)*g;
    % Relative areas [1 r]. Length factors follow from dx and d/dx.
    mass = @(v) a*v(1)*Q1 + r*(1-a)*v(2)*Q2;
    grad = @(v) v(1)/a*H1 + r*v(2)/(1-a)*H2;
    Q = mass([1 1]);
    H = grad([1 1]);
    C = C1+r*C2;
    sections = [b b;h h*r];
    for plane = 1:2
        inertia = (sections(plane,:)/L).^2/12; % I/(A L^2)
        K = [s*H,-s*C; -s*C',grad(inertia)+s*Q];
        M = blkdiag(Q,mass(inertia));
        spectra(i,(1:6)+(plane-1)*6) = lowestSix(K,M);
    end
    % Rectangular Saint-Venant constant J divided by polar moment Ip.
    t = min(sections)./max(sections);
    k = (1:2:99)';
    JoverIp = 4*t.^2./(1+t.^2).*(1-192*t/pi^5.*sum(tanh(pi*k./(2*t))./k.^5,1));
    polar = sum((sections/L).^2,1)/12;
    spectra(i,13:18) = lowestSix(grad(g*polar.*JoverIp),mass(polar));
    spectra(i,19:24) = lowestSix(H,Q);
end
spectra = spectra.*(sqrt(X(:,6)./X(:,8))./(2*pi*X(:,1)));
[sorted,idx] = sort(spectra,2);
F = sorted(:,1:6);
names = ["By"+(1:6),"Bz"+(1:6),"T"+(1:6),"A"+(1:6)];
family = names(idx(:,1:6));
end

function omega = lowestSix(K,M)
d = sort(eig(K,M,'chol'));
assert(isreal(d) && all(isfinite(d) & d>0),'stepstudy:BeamModes','Invalid 1D spectrum.')
omega = sqrt(d(1:6))';
end
