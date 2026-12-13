function [F,nodes] = pdeCheck(x,f6)
%pdeCheck Independent check with PDE Toolbox quadratic tetrahedra.
% Extrude the eight corners of the x-z outline along y. The front cap
% faces -y, the back cap +y. Side winding follows the outline.
L = x(1); b = x(2); H = x(3)/2; h = H*x(4); a = x(5)*L;
xz = [0 -H;a -H;a -h;L -h;L h;a h;a H;0 H];
front = [xz(:,1),-b/2*ones(8,1),xz(:,2)];
back = front; back(:,2) = b/2;
cap = [1 2 3;1 3 6;1 6 8;6 7 8;3 4 5;3 5 6];
i = (1:8)'; j = [2:8 1]';
tri = [cap;8+fliplr(cap);i,i+8,j+8;i,j+8,j];
g = fegeometry(triangulation(tri,[front;back]));
assert(g.NumCells==1 && g.NumFaces==10,'stepstudy:PDEGeometry','Unexpected shape.')
m = femodel(AnalysisType="structuralModal",Geometry=g);
m.MaterialProperties = materialProperties(YoungsModulus=x(6),PoissonsRatio=x(7),MassDensity=x(8));
m.FaceBC(nearestFace(g,[0 0 0])) = faceBC(Constraint="fixed");
m = generateMesh(m,Hmax=min(b,2*H)/3,GeometricOrder="quadratic");
r = solve(m,FrequencyRange=[-1,2*pi*1.25*f6]);
f = sort(r.NaturalFrequencies(:)/(2*pi));
assert(numel(f)>=6 && all(f>0),'stepstudy:PDEModes','Expected at least six modes.')
F = f(1:6)';
nodes = size(m.Geometry.Mesh.Nodes,2);
end
