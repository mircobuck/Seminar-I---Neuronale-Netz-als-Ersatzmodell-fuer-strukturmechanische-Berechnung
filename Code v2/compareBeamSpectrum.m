function [frequencyHz,eigenvalue] = compareBeamSpectrum(x,includeFEM)
%compareBeamSpectrum Predict six frequency ranks and lambda in s^-2 for one beam.
% [f,lambda] = compareBeamSpectrum() uses the worked example. Columns of x
% are L, b, h1 [m], h2/h1, L1/L, E [Pa], nu, rho [kg/m^3]. Set the second
% argument to true for a fresh 3D solve. Neural models use seed 42, N = 384.
arguments
    x (1,8) double {mustBeReal,mustBeFinite} = [.90 .08 .10 .60 .40 140e9 .30 6000]
    includeFEM (1,1) logical = false
end
root = fileparts(mfilename('fullpath'));
old = path;
reset = onCleanup(@()path(old));
addpath(root,fullfile(root,'workflows','frequency_neural'),fullfile(root,'workflows','frequency'), ...
    fullfile(root,'workflows','stepped_beam'),'-begin')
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
    warning('freqnet:Extrapolation','Beam outside the training parameter range.')
end
base = fullfile(root,"experiments","frequency_v1","models");
folder = fullfile(root,"experiments","frequency_neural_v1","models");
id = geometry+"_384_1";
new = load(fullfile(folder,id+".mat"),'records');
gp = load(fullfile(base,id+"_gpr_modes.mat"),'r');
mlp = load(fullfile(base,id+"_mlp_modes.mat"),'r');
D = freqstudy.features(x);
values = [D.B;freqstudy.predict(gp.r.nets{1},D);freqstudy.predict(mlp.r.nets{1},D); ...
    freqnet.predict(new.records{1}.nets{1},D);freqnet.predict(new.records{2}.nets{1},D); ...
    freqnet.predict(new.records{3}.nets{1},D)]';
labels = ["Beam1D","GPR","MLP","DeepONet","PINN","Control"];
if includeFEM
    values(:,end+1) = stepstudy.solid(x,3)';
    labels(end+1) = "FEM3D";
end
frequencyHz = array2table(values,'VariableNames',labels,'RowNames',"Rank"+(1:6));
eigenvalue = array2table((2*pi*values).^2,'VariableNames',labels,'RowNames',"Rank"+(1:6));
end
