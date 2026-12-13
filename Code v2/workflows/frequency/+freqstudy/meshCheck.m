function checks = meshCheck(out,T)
%meshCheck Post-evaluation Q2 mesh study, without selecting cases by error.
% Check both geometries of the first two main pairs per step group and the
% first six gap pairs. Each solve is reusable independently after interruption.
% mesh_modes.mat contains the sampled displacements and full 6-by-6 MACs.
% mesh_checks.csv has one row per base mode. diffPct compares the same
% frequency rank against divisor 5. matchedDiffPct follows the assignment
% maximizing the sum of volume-weighted MAC scores. macMargin subtracts
% the best alternative in either the assigned row or column. gapPct is
% the smallest adjacent frequency gap of the two assigned modes, relative
% to the lower frequency. familyFine and dominanceFine follow matchedRank.
% A match is flagged if MAC < .90, margin < .10, gap < .10 percent,
% dominant energy fraction < .50 on either mesh, or polarizations differ.
% These are screening thresholds. No flagged case is dropped or relabeled.
folder = fullfile(out,'mesh_parts');
if ~isfolder(folder), mkdir(folder), end
cases = selectedPairs(T);
blocks = cell(height(cases),1);
samples = cell(height(cases),1);
for i=1:height(cases)
    t = cases(i,:);
    x = t{1,{'L_m','b_m','h1_m','r','alpha','E_Pa','nu','rho_kg_m3'}};
    stem = sprintf('%s_%d_%s',string(t.split),t.pair,string(t.geometry));
    fprintf('Mesh check %d/%d | %s\n',i,height(cases),stem)
    base = solveOnce(fullfile(folder,[stem '_d3.mat']),x,3);
    fine = solveOnce(fullfile(folder,[stem '_d5.mat']),x,5);
    [blocks{i},mac] = compareModes(t,x,base,fine);
    samples{i} = struct('caseData',t,'base',base,'fine',fine,'mac',mac);
end
checks = vertcat(blocks{:});
samples = vertcat(samples{:});
file = fullfile(out,'mesh_modes.mat');
save(fullfile(folder,'modes.partial.mat'),'samples','checks')
movefile(fullfile(folder,'modes.partial.mat'),file,'f')
writetable(checks,fullfile(folder,'checks.partial.csv'))
movefile(fullfile(folder,'checks.partial.csv'),fullfile(out,'mesh_checks.csv'),'f')
fprintf('Mesh study: %d beams | maximum rank shift %.4g %% | %d ambiguous ranks\n', ...
    height(cases),max(checks.diffPct),nnz(checks.ambiguous))
end

function cases = selectedPairs(T)
main = string(T.split)=="main";
gap = string(T.split)=="gap";
stepped = string(T.geometry)=="stepped";
use = false(height(T),1);
for group=1:3
    ids = unique(T.pair(main & stepped & T.group==group));
    use = use | (main & ismember(T.pair,ids(1:2)));
end
ids = unique(T.pair(gap & stepped));
use = use | (gap & ismember(T.pair,ids(1:6)));
cases = sortrows(T(use,:),{'split','pair','geometry'});
assert(height(cases)==24 && all(cases.pair(1:2:end)==cases.pair(2:2:end)) && ...
    all(string(cases.geometry(1:2:end))=="stepped") && ...
    all(string(cases.geometry(2:2:end))=="uniform"), ...
    'freqstudy:MeshPairs','Expected 12 complete pairs for mesh diagnostics.')
end

function solution = solveOnce(file,x,divisor)
if isfile(file)
    s = load(file,'solution');
    if isequal(s.solution.parameters,x) && s.solution.divisor==divisor
        solution = s.solution;
        return
    end
end
[hz,info,modes] = stepstudy.solid(x,divisor);
solution = struct('parameters',x,'divisor',divisor,'hz',hz(:), ...
    'info',info,'modes',modes);
tmp = [file '.partial.mat'];
save(tmp,'solution')
movefile(tmp,file,'f')
end

function [r,mac] = compareModes(t,x,b,f)
% MAC uses volume-weighted displacements of the same physical sample points.
assert(isequal(b.modes.xyz,f.modes.xyz) && isequal(b.modes.weight,f.modes.weight), ...
    'freqstudy:MeshGrid','Base and refined modes must use the same positions.')
A = normalizedModes(b.modes);
B = normalizedModes(f.modes);
mac = min(1,abs(A'*B).^2);
% Exhaustively maximize total MAC for a bijection of the six retained modes.
% No rank change is applied to surrogate targets or error metrics.
choices = flipud(perms(1:6));
[~,best] = max(sum(mac((1:6)+6*(choices-1)),2));
j = choices(best,:).';
idx = sub2ind([6,6],(1:6)',j);
remaining = mac;
remaining(idx) = -Inf;
byColumn = max(remaining,[],1).';
competitor = max(max(remaining,[],2),byColumn(j));
fineGap = nearestGap(f.hz);
[~,mode] = stepstudy.beam(x);
r = repmat(t(:,{'pair','geometry','split','group'}),6,1);
r.rank = (1:6)';
r.referenceHz = t{1,cellstr("solidHz"+(1:6))}.';
r.baseHz = b.hz;
r.fineHz = f.hz;
r.diffPct = 100*abs(b.hz./f.hz-1);
r.matchedRank = j;
r.matchedFineHz = f.hz(j);
r.matchedDiffPct = 100*abs(b.hz./r.matchedFineHz-1);
r.macRank = diag(mac);
r.macMatched = mac(idx);
r.macMargin = r.macMatched-competitor;
r.gapPct = min(nearestGap(b.hz),fineGap(j));
% Heuristic flags for inspecting a match, not a proof of mode identity.
r.ambiguous = double(r.macMatched<.90 | r.macMargin<.10 | r.gapPct<.10 | ...
    min(b.modes.dominance,f.modes.dominance(j))<.50 | ...
    b.modes.family~=f.modes.family(j));
r.mode1D = mode(:);
r.familyBase = b.modes.family;
r.familyFine = f.modes.family(j);
r.dominanceBase = b.modes.dominance;
r.dominanceFine = f.modes.dominance(j);
r.nodesBase = repmat(b.info.nodes,6,1);
r.nodesFine = repmat(f.info.nodes,6,1);
end

function A = normalizedModes(modes)
A = reshape(sqrt(modes.weight).*modes.U,[],6);
A = A./vecnorm(A);
end

function pct = nearestGap(hz)
% Only gaps within the six computed ranks are observable.
d = 100*diff(hz)./hz(1:end-1);
pct = min([Inf;d],[d;Inf]);
end
