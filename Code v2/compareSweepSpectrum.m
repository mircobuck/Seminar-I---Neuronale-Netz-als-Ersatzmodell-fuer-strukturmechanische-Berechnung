function [frequencyHz,eigenvalue] = compareSweepSpectrum(x,includeFEM,seed,experiment)
%compareSweepSpectrum Apply the seven selected frequency models to one beam.
% Input order: L, b, h1 [m], h2/h1, L1/L, E [Pa], nu, rho [kg/m^3].
% Both tables preserve all six predicted rank positions without sorting.
arguments
    x (1,8) double {mustBeReal,mustBeFinite} = [.90 .08 .10 .60 .40 140e9 .30 6000]
    includeFEM (1,1) logical = false
    seed (1,1) double {mustBeMember(seed,[42 43 44])} = 42
    experiment (1,1) string = "frequency_sweep_v1"
end
assert(~isempty(regexp(experiment,'^frequency_sweep_[A-Za-z0-9_]+$','once')))
root = string(fileparts(mfilename('fullpath')));
old = path;
restore = onCleanup(@()path(old));
addpath(root,fullfile(root,'workflows','frequency_neural'),fullfile(root,'workflows','frequency'), ...
    fullfile(root,'workflows','frequency_sweep'),fullfile(root,'workflows','stepped_beam'),'-begin')
base = fullfile(root,"experiments","frequency_v1");
out = fullfile(root,"experiments",experiment);
stepstudy.validateBeams(x)
geometry = "stepped";
if x(4)==1
    geometry = "uniform";
    x(5) = .5;
end
lo = [.60 .060 .080 .30 .10 70e9 .25 2700];
hi = [1.2 .100 .140 .95 .90 210e9 .35 8900];
if geometry=="uniform", hi(4) = 1; end
if any(x<lo | x>hi)
    warning('freqsweep:Extrapolation','Beam outside the training domain.')
end
D = freqstudy.features(x);
methods = ["mlp","pod_mlp","gpr","pod_gpr","rbf","deeponet","pinn","control"];
names = ["Beam1D","MLP","POD_MLP","GPR","POD_GPR","RBF","DeepONet","PINN","Control"];
values = zeros(6,numel(names));
values(:,1) = D.B';
for i = 1:numel(methods)
    [nets,predict] = freqsweep.bundle(base,out,geometry,methods(i));
    k = 1;
    if numel(nets)>1, k = seed-41; end
    values(:,i+1) = predict(nets{k},D)';
end
if includeFEM
    values(:,end+1) = stepstudy.solid(x,3)';
    names(end+1) = "FEM3D";
end
frequencyHz = array2table(values,'VariableNames',names,'RowNames',"Rank"+(1:6));
eigenvalue = array2table((2*pi*values).^2,'VariableNames',names,'RowNames',"Rank"+(1:6));
end
