function T = curveReferences(root,outDir,workers,readOnly)
%curveReferences Persist 24 beams at a time. A completed block is reusable.
% workers=0 executes locally. Positive values require an existing pool.
arguments
    root
    outDir
    workers (1,1) double {mustBeInteger,mustBeNonnegative} = 0
    readOnly (1,1) logical = false
end
folder = fullfile(outDir,'references');
if ~readOnly && ~isfolder(folder), mkdir(folder), end
D = stepstudy.curveDesign();
oldFile = fullfile(root,'experiments','stepped_beam_24','references.csv');
start = tic;
chunks = cell(20,1);
for b=1:20
    rows = (b-1)*24+(1:24);
    design = D(rows,:);
    file = fullfile(folder,sprintf('block_%02d.csv',b));
    if ~isfile(file)
        assert(~readOnly,'stepstudy:MissingBlock', ...
            'Missing block %d. Run runSteppedBeamCurve("generate") first.',b)
        if b==1 && isfile(oldFile)
            chunk = readtable(oldFile);
            chunk.split = design.split;
            chunk.block = design.block;
            chunk.group = design.group;
        else
            chunk = solveBlock(design,workers);
        end
        chunk = chunk(:,[string(D.Properties.VariableNames), ...
            "seconds","nodes","freeDofs","volume_m3","relativeResidual","solidHz"+(1:6)]);
        verifyBlock(chunk,design)
        pending = [file '.partial.csv'];
        writetable(chunk,pending)
        movefile(pending,file)
    end
    chunk = readtable(file,'TextType','string');
    verifyBlock(chunk,design)
    chunks{b} = chunk;
    fprintf('Block %02d/20 | %s | %d/480 complete | %.1f s elapsed | max residual %.3g\n', ...
        b,chunk.split(1),24*b,toc(start),max(chunk.relativeResidual))
end
T = vertcat(chunks{:});
end

function T = solveBlock(T,workers)
X = T{:,2:9};
n = size(X,1);
F = zeros(n,6);
info = zeros(n,5);
parfor (i=1:n,workers)
    start = tic;
    [F(i,:),meta] = stepstudy.solid(X(i,:),3);
    info(i,:) = [toc(start),meta.nodes,meta.freeDofs,meta.volume,meta.residual];
end
T = [T,array2table([info,F],'VariableNames',["seconds","nodes","freeDofs", ...
    "volume_m3","relativeResidual","solidHz"+(1:6)])];
end

function verifyBlock(T,D)
assert(isequal(T.beam,D.beam) && isequal(T.split,D.split) && ...
    isequal(T.block,D.block) && isequal(T.group,D.group) && ...
    all(abs(T{:,2:11}./D{:,2:11}-1)<1e-12,'all'), ...
    'stepstudy:BlockDesign','Reference block and design do not match.')
F = T{:,cellstr("solidHz"+(1:6))};
vol = D.b_m.*(D.L1_m.*D.h1_m+(D.L_m-D.L1_m).*D.h2_m);
assert(all(isfinite(F) & F>0,'all') && all(diff(F,1,2)>=0,'all') && ...
    all(abs(T.volume_m3./vol-1)<1e-9) && all(T.relativeResidual<1e-6), ...
    'stepstudy:InvalidReference','Invalid frequencies, volume or eigenpair residual.')
end
