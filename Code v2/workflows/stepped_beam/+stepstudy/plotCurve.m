function plotCurve(out)
%plotCurve Plot absolute relative errors on the identical test set at all N.
S = readtable(fullfile(out,'summary.csv'),'TextType','string');
G = readtable(fullfile(out,'by_step.csv'),'TextType','string');
models = ["DirectMLP","ScaledMLP","Beam1D","LinearCorrection","MultiFidelityMLP"];
names = ["Direktes MLP","Skaliertes MLP","1D-Balken","Lineare Korrektur","Multi-Fidelity-MLP"];
colors = [.50 .29 .62;.37 .48 .63;.84 .37 .07;.13 .32 .57;0 .46 .38];
ink = [.10 .17 .24];
sizes = unique(S.nTrain);
x = 1:numel(sizes);
meanError = zeros(5,5);
for k=1:5
    meanError(k,:) = S.mapePct(S.model==models(k))';
end
mf = S(S.model=="MultiFidelityMLP",:);
fig = figure('Visible','off','Color','white','Position',[60 60 1240 550]);
cleanup = onCleanup(@() close(fig));
layout = tiledlayout(fig,1,2,'TileSpacing','loose','Padding','loose');
title(layout,'Eigenfrequenzen von Sprungbalken bei wachsendem Trainingssatz', ...
    'Color',ink,'FontName','Arial','FontSize',18)
subtitle(layout,'96 feste Prüfbalken  |  Sechs Frequenzen je Balken  |  Drei Netzstarts  |  Vier Auswahlen bis 192 Fälle', ...
    'Color',ink,'FontSize',11)
ax = nexttile(layout);
styleAxes(ax,sizes,ink)
set(ax,'YScale','log','YMinorGrid','off')
hold(ax,'on')
handles = gobjects(1,5);
for k=1:5
    handles(k) = draw(ax,x,meanError(k,:),colors(k,:),k);
end
title(ax,'Direkte und physikgestützte Modelle','Color',ink,'FontSize',14)
ylabel(ax,'Mittlerer absoluter relativer Fehler in %  (logarithmisch)')
ticks = [.05 .1 .2 .5 1 2 5 10 20 50 100];
lower = max(ticks(ticks<min(meanError,[],'all')));
upper = min(ticks(ticks>max(meanError,[],'all')));
ylim(ax,[lower upper])
yticks(ax,ticks)
formatTicks(ax)
ax2 = nexttile(layout);
styleAxes(ax2,sizes,ink)
hold(ax2,'on')
fill(ax2,[x fliplr(x)],[mf.minMapePct' fliplr(mf.maxMapePct')],colors(5,:), ...
    'EdgeColor','none','FaceAlpha',.15)
for k=3:5
    draw(ax2,x,meanError(k,:),colors(k,:),k);
end
title(ax2,'Wie viel verbessert die Korrektur?','Color',ink,'FontSize',14)
subtitle(ax2,'Grüne Fläche zwischen kleinstem und größtem MLP-Fehler je Trainingsgröße', ...
    'Color',ink,'FontSize',9)
ylabel(ax2,'Mittlerer absoluter relativer Fehler in %')
ylim(ax2,[0 1.14*max([mf.maxMapePct;meanError(3,:)';meanError(4,:)'])])
formatTicks(ax2)
leg = legend(ax,handles,names,'Orientation','horizontal','Box','off', ...
    'FontSize',10,'TextColor',ink);
leg.Layout.Tile = 'south';
exportgraphics(fig,fullfile(out,'lernkurve.png'),'Resolution',170, ...
    'BackgroundColor','white','Padding',24)
plotGroups(out,G,models,names,colors,ink,sizes)
end

function plotGroups(out,G,models,names,colors,ink,sizes)
fig = figure('Visible','off','Color','white','Position',[80 80 1250 510]);
cleanup = onCleanup(@() close(fig));
layout = tiledlayout(fig,1,3,'TileSpacing','loose','Padding','loose');
title(layout,'Welchen Einfluss hat die Stärke des Höhensprungs?', ...
    'FontName','Arial','FontSize',18,'Color',ink)
subtitle(layout,'Je 32 feste Prüfbalken pro Gruppe  |  r = Höhe nach dem Sprung / Höhe an der Einspannung', ...
    'FontSize',11,'Color',ink)
steps = ["strong" "medium" "weak"];
labels = ["Starker Sprung" "Mittlerer Sprung" "Schwacher Sprung"];
ranges = ["0,30 ≤ r < 0,517","0,517 ≤ r < 0,733","0,733 ≤ r ≤ 0,95"];
top = 1.12*max([G.Beam1DPct;G.MultiFidelityMLPPct;G.LinearCorrectionPct]);
for i=1:3
    ax = nexttile(layout);
    styleAxes(ax,sizes,ink)
    hold(ax,'on')
    s = G(G.step==steps(i),:);
    handles = gobjects(1,3);
    for k=3:5
        handles(k-2) = draw(ax,1:numel(sizes),s.(models(k)+"Pct"),colors(k,:),k);
    end
    title(ax,labels(i),'Color',ink,'FontSize',14)
    subtitle(ax,ranges(i),'Color',ink,'FontSize',11,'Interpreter','none')
    if i==1, ylabel(ax,'Mittlerer absoluter relativer Fehler in %'), end
    ylim(ax,[0 top])
    formatTicks(ax)
end
leg = legend(ax,handles,names(3:5),'Orientation','horizontal','Box','off', ...
    'FontSize',10,'TextColor',ink);
leg.Layout.Tile = 'south';
exportgraphics(fig,fullfile(out,'sprungstaerke.png'),'Resolution',170, ...
    'BackgroundColor','white','Padding',24)
end

function styleAxes(ax,sizes,ink)
set(ax,'FontName','Arial','FontSize',11,'XColor',ink,'YColor',ink, ...
    'Color','white','YGrid','on','GridColor',ink,'GridAlpha',.15,'Box','off', ...
    'TickLength',[0 0],'XLim',[.8 numel(sizes)+.2], ...
    'XTick',1:numel(sizes),'XTickLabel',string(sizes))
xlabel(ax,'Anzahl der FEM-Trainingsbalken')
end

function h = draw(ax,x,y,color,k)
styles = ["-o","-s","--","-d","-o"];
h = plot(ax,x,y,styles(k),'Color',color,'MarkerFaceColor',color, ...
    'MarkerSize',6,'LineWidth',2.2);
end

function formatTicks(ax)
yticklabels(ax,replace(string(yticks(ax)),'.',','))
end
