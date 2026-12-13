function X = design(n,seed)
%design Maximin Latin hypercube. Defaults reproduce the original 24 cases.
% SI columns: L, b, h1, h2/h1, L1/L, E, nu, rho.
arguments
    n (1,1) double {mustBeInteger,mustBePositive} = 24
    seed (1,1) double {mustBeInteger,mustBeNonnegative} = 20261212
end
previous = rng;
restore = onCleanup(@() rng(previous));
rng(seed,'twister')
lo = [.60 .060 .080 .30 .10  70e9 .25 2700];
hi = [1.2 .100 .140 .95 .90 210e9 .35 8900];
X = lo + (hi-lo).*lhsdesign(n,8,'criterion','maximin','iterations',100);
end
