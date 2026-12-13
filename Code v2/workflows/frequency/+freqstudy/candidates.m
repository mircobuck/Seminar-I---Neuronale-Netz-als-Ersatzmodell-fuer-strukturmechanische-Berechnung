function cfgs = candidates(method)
% Fixed candidate order for validation and deterministic tie breaking.
base = struct('index',1,'widths',[],'rank',0,'centerFraction',0, ...
    'width',0,'kernel',"",'sigma',0,'lambda',1e-3);
cfgs = repmat(base,1,0);
switch string(method)
    case "mlp"
        sizes = {12,24,48,[12 12]};
        for k = 1:numel(sizes)
            c = base; c.widths = sizes{k};
            cfgs(end+1) = c; %#ok<AGROW>
        end
    case "pod_mlp"
        for r = [2 4 6]
            for w = [12 24]
                c = base; c.rank = r; c.widths = w;
                cfgs(end+1) = c; %#ok<AGROW>
            end
        end
    case "rbf"
        for fraction = [0.25 0.5 1]
            for width = [1 2]
                c = base; c.centerFraction = fraction; c.width = width;
                cfgs(end+1) = c; %#ok<AGROW>
            end
        end
    case {"gpr","pod_gpr"}
        ranks = 0; noise = [1e-4 1e-3];
        if string(method)=="pod_gpr"
            ranks = [2 4 6]; noise = 1e-4;
        end
        for r = ranks
            for kernel = ["ardmatern52","ardsquaredexponential"]
                for sigma = noise
                    c = base; c.rank = r; c.kernel = kernel; c.sigma = sigma; c.lambda = 0;
                    cfgs(end+1) = c; %#ok<AGROW>
                end
            end
        end
    case {"beam","mean","linear"}
        cfgs = base;
        if string(method)~="linear", cfgs.lambda = 0; end
    case "shared"
        cfgs = base; cfgs.widths = 12;
    case "experts"
        cfgs = base; cfgs.widths = [6 6 3 2];
    otherwise
        error('freqstudy:Method','Unknown method %s.',method)
end
for k = 1:numel(cfgs), cfgs(k).index = k; end
end
