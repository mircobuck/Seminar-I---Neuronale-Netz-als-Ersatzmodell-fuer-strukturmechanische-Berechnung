function plotResults(T,outDir)
%plotResults Show errors on held-out beams. Works from the CSVs alone.
S = readtable(fullfile(outDir,'summary.csv'),'TextType','string');
R = readtable(fullfile(outDir,'by_rank.csv'));
names = ["DirectMLP","ScaledMLP","Beam1D","MeanCorrection","LinearCorrection","MultiFidelityMLP"];
labels = ["Direktes MLP","Skaliertes MLP","1D-Balken","Mittlere Korrektur", ...
    "Lineare Korrektur","Multi-Fidelity-MLP"];
colors = [0.50 0.29 0.62;0.35 0.45 0.61;0.83 0.37 0.09; ...
    0.43 0.47 0.52;0.15 0.33 0.55;0.00 0.47 0.40];
[~,index] = ismember(names,S.method);
S = S(index,:);
ink = [0.10 0.17 0.24];
fig = figure('Visible','off','Color','white','Position',[80 80 1210 510]);
cleanup = onCleanup(@() close(fig));
layout = tiledlayout(fig,1,2,'TileSpacing','loose','Padding','loose');
title(layout,'Eigenfrequenzen von 24 Kragbalken mit Höhensprung', ...
    'FontName','Arial','FontSize',19,'Color',ink)
subtitle(layout,sprintf('Je 23 Trainingsfälle und ein Prüffall   |   Sechs Frequenzen je Balken   |   Drei Netzstarts   |   h_2/h_1 von %s bis %s', ...
    decimal(min(T.r)),decimal(max(T.r))),'FontSize',11,'Color',ink)
ax = nexttile(layout);
hold(ax,'on')
set(ax,'XScale','log','YDir','reverse','YLim',[.35 6.65],'YTick',1:6, ...
    'YTickLabel',labels,'XGrid','on','XMinorGrid','off','TickLength',[0 0])
low = 10^floor(log10(min(S.mapePct)));
high = 10^ceil(log10(max(S.mapePct)*2.8));
xlim(ax,[low high])
ticks = reshape([1;2;5]*10.^(log10(low):log10(high)),1,[]);
ticks = ticks(ticks<=high);
xticks(ax,ticks)
xticklabels(ax,replace(string(ticks),'.',','))
for i=1:6
    v = S.mapePct(i);
    plot(ax,[low v],[i i],'-','Color',colors(i,:),'LineWidth',2)
    plot(ax,v,i,'o','Color',colors(i,:),'MarkerFaceColor',colors(i,:),'MarkerSize',8)
    text(ax,1.14*v,i,decimal(v)+" %",'Color',ink,'FontName','Arial', ...
        'FontSize',11,'FontWeight','bold','VerticalAlignment','middle')
end
title(ax,'Alle sechs Frequenzen','FontSize',14,'Color',ink)
xlabel(ax,'Mittlerer absoluter relativer Fehler in %  (logarithmisch)')
ax2 = nexttile(layout);
hold(ax2,'on')
for i=[3 5 6]
    plot(ax2,1:6,R.(names(i)+"Pct"),'-o','Color',colors(i,:), ...
        'MarkerFaceColor',colors(i,:),'LineWidth',2.2,'MarkerSize',6, ...
        'DisplayName',labels(i))
end
xlim(ax2,[.8 6.2])
ylim(ax2,[0 1.18*max([R.Beam1DPct;R.LinearCorrectionPct;R.MultiFidelityMLPPct])])
xticks(ax2,1:6)
set(ax2,'YGrid','on','TickLength',[0 0])
yticklabels(ax2,replace(string(yticks(ax2)),'.',','))
title(ax2,'Fehler nach Frequenzrang','FontSize',14,'Color',ink)
xlabel(ax2,'Rang der aufsteigend sortierten Frequenz')
ylabel(ax2,'Mittlerer absoluter relativer Fehler in %')
for a=[ax ax2]
    set(a,'FontName','Arial','FontSize',11,'XColor',ink,'YColor',ink, ...
        'Color','white','GridColor',ink,'GridAlpha',.15,'Box','off')
end
legend(ax2,'Location','southoutside','Orientation','horizontal', ...
    'NumColumns',3,'Box','off','FontSize',9,'TextColor',ink)
exportgraphics(fig,fullfile(outDir,'vergleich.png'),'Resolution',170,'BackgroundColor','white','Padding',24)
byBeam = readtable(fullfile(outDir,'by_beam.csv'));
plotStepEffect(T,byBeam,outDir,ink,colors)
end

function plotStepEffect(T,B,outDir,ink,colors)
% Sort only after validation. Group membership never enters the models.
[r,idx] = sort(T.r);
assert(isequal(T.beam,B.beam),'stepstudy:Order','Mismatched beam IDs.')
fig = figure('Visible','off','Color','white','Position',[80 80 1140 490]);
cleanup = onCleanup(@() close(fig));
layout = tiledlayout(fig,1,3,'TileSpacing','loose','Padding','loose');
title(layout,'Wie viel hilft die Korrektur bei einem starken Höhensprung?', ...
    'FontName','Arial','FontSize',18,'Color',ink)
subtitle(layout,'Jeder Punkt steht für einen Prüfbalken. Die horizontalen Linien zeigen den Mittelwert der acht Balken je Gruppe.', ...
    'FontSize',11,'Color',ink)
label = ["Starker Sprung","Mittlerer Sprung","Schwacher Sprung"];
y = [B.Beam1DPct(idx),B.MultiFidelityMLPPct(idx)];
top = ceil(2*max(y,[],'all'))/2+.24;
for k=1:3
    j = (1:8)+8*(k-1);
    ax = nexttile(layout);
    hold(ax,'on')
    x = r(j);
    avg = mean(y(j,:),1);
    plot(ax,[x x]',y(j,:)','Color',[.77 .81 .84],'LineWidth',1.25)
    for m=1:2
        c = colors(3*m,:);
        plot(ax,[min(x)-.02,max(x)+.02],[avg(m) avg(m)],'Color',c,'LineWidth',1.6)
        plot(ax,x,y(j,m),'o','MarkerSize',7,'MarkerFaceColor',c,'Color','white')
    end
    title(ax,label(k),'FontSize',13,'Color',ink)
    subtitle(ax,"1D  "+decimal(avg(1))+" %     MLP  "+decimal(avg(2))+" %", ...
        'Color',ink,'FontSize',11)
    set(ax,'FontName','Arial','FontSize',11,'XColor',ink,'YColor',ink, ...
        'Color','white','YGrid','on','GridColor',ink,'GridAlpha',.15,'Box','off', ...
        'TickLength',[0 0],'YLim',[0 top],'XLim',[min(x)-.022 max(x)+.022])
    xticks(ax,ceil(min(x)*20)/20:.05:max(x)+.015)
    xticklabels(ax,replace(string(xticks(ax)),'.',','))
    yticklabels(ax,replace(string(yticks(ax)),'.',','))
    if k==1, ylabel(ax,'Mittlerer absoluter relativer Fehler in %'), end
    if k==2, xlabel(ax,'Höhenverhältnis h_2/h_1'), end
end
h1 = plot(ax,NaN,NaN,'-o','Color',colors(3,:),'MarkerFaceColor',colors(3,:));
h2 = plot(ax,NaN,NaN,'-o','Color',colors(6,:),'MarkerFaceColor',colors(6,:));
leg = legend(ax,[h1 h2],{'1D-Balken','Multi-Fidelity-MLP'}, ...
    'Orientation','horizontal','Box','off','FontSize',11,'TextColor',ink);
leg.Layout.Tile = 'south';
exportgraphics(fig,fullfile(outDir,'sprunghoehe.png'),'Resolution',170,'BackgroundColor','white','Padding',24)
end

function s = decimal(x)
s = replace(string(sprintf('%.2f',x)),'.',',');
end
