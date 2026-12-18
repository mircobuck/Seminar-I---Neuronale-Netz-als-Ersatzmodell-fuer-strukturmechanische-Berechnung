function C = design(method,geometry)
%design Include the pilot plans and a balanced activation/depth/width grid.
arguments
    method (1,1) string {mustBeMember(method,["pinn","deeponet"])}
    geometry (1,1) string {mustBeMember(geometry,["uniform","stepped"])}
end
folder = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if method=="pinn", geometry = "stepped"; end % Same PINN contrasts for both geometries.
name = method+"_"+geometry+".csv";
C = readtable(fullfile(folder,"frequency_tuning","plans",name),'TextType','string');
assert(isequal(C.id,(1:24)') && all(C.latent==0 | C.beta==0))
C.activation = repmat("tanh",height(C),1);
grid = repmat(C(1,:),90,1);
grid.id = (25:114)';
grid.depth = repelem((1:5)',18);
grid.width = repmat(repelem([32;64],9),5,1);
grid.activation = repmat(repelem(["tanh";"silu";"softplus"],3),10,1);
grid.optimizer = repmat(["lbfgs";"adam";"hybrid"],30,1);
grid.rate = .01*double(grid.optimizer~="lbfgs");
C = [C;grid];
assert(height(unique(C(:,2:end)))==height(C))
end
