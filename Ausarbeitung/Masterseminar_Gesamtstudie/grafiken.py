"""Abbildungen und unabhängige Neuauswertung der CSV-Dateien. Kein MATLAB-Aufruf."""
from pathlib import Path
import math
import sys
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon
from matplotlib.ticker import FuncFormatter, FixedLocator, NullLocator
import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
DATA = HERE.parents[1] / 'Code v2' / 'experiments'
ART = HERE / 'abbildungen'
ART.mkdir(exist_ok=True)
INK, TEAL, ORANGE, GRAY = '#142e47', '#007870', '#bf5626', '#587184'
PALE = '#d9e3e7'
plt.rcParams.update({'font.size':10, 'font.family':'DejaVu Sans','axes.labelcolor':INK,
                     'xtick.color':INK, 'ytick.color':INK, 'text.color': INK,
                     'pdf.fonttype':42, 'axes.spines.top': False,'axes.spines.right':False,
                     'axes.spines.left':False,'axes.edgecolor':PALE, 'axes.axisbelow':True})

def fmt(n, digits=3):
    return f'{n:.{digits}f}'.replace('.', ',')

def save(fig, name, png=False):
    fig.savefig(ART/(name+'.pdf'),bbox_inches='tight',pad_inches=.05,metadata={'Creator':'Masterseminar I'})
    if png:
        fig.savefig(ART/(name+'.png'),bbox_inches='tight',pad_inches=.09,dpi=240)
    plt.close(fig)

def beam():
    fig,ax=plt.subplots(figsize=(8,3.55))
    def face(xy,c,edge=INK,lw=1):
        ax.add_patch(Polygon(xy,facecolor=c,edgecolor=edge,linewidth=lw,joinstyle='round'))
    def line(x1,y1,x2,y2,c=GRAY,w=.8,ls='-'):
        ax.plot([x1,x2],[y1,y2],color=c,lw=w,ls=ls,solid_capstyle='round')
    def dim(a,b,tx,ty,text):
        ax.annotate('',xy=a,xytext=b,arrowprops=dict(arrowstyle='<->',lw=.85,color=INK,shrinkA=0,shrinkB=0))
        ax.text(tx,ty,text,ha='center',va='center',fontsize=12,color=INK)
    s,L,u,v,H,h=5.1,10.6,.92,.59,1.26,.66
    face([(-.36,-1.7),(-.36,1.72),(1.3,2.77),(1.3,-.67)],'#edf2f5','#9eb3bd')
    for y in np.arange(-1.68,1.66,.19):
        line(-.355,y,1.295,y+1.04,'#c7d7de',.65)
    face([(0,H),(u,H+v),(s+u,H+v),(s,H)],'#9cc9ce')
    face([(s,-H),(s,H),(s+u,H+v),(s+u,-H+v)],'#314d66')
    face([(0,-H),(0,H),(s,H),(s,-H)],'#4d899b')
    face([(s,h),(s+u,h+v),(L+u,h+v),(L,h)],'#9ad8cb')
    face([(L,-h),(L,h),(L+u,h+v),(L+u,-h+v)],'#00645f')
    face([(s,h),(L,h),(L,-h),(s,-h)],'#2e998d')
    for x0,x1,height in [(0,s,H),(s,L,h)]:
        for x in np.linspace(x0,x1,10)[1:-1]:
            line(x,-height,x,height,'#e1f4ef',.32)
            line(x,height,x+u,height+v,'#edf8f7',.36)
        for y in np.linspace(-height,height,7 if x0==0 else 4)[1:-1]:
            line(x0,y,x1,y,'#e1f4ef',.32)
    line(0,0,L,0,'white',.85,(0,(7,3,1,3)))
    for x,y in [(0,-H),(s,-H),(L,-h)]:
        line(x,y-.07,x,-2.16 if x!=s else -1.6)
    dim((0,-1.53),(s,-1.53),s/2,-1.76,r'$\alpha\,L$')
    dim((0,-2.1),(L,-2.1),L/2,-2.34,r'$L$')
    for y in (-H,H):line(-.86,y,-.04,y)
    dim((-.77,-H),(-.77,H),-1.11,0,r'$h_1$')
    for y in (-h+v,h+v):line(L+u+.05,y,L+u+.62,y)
    dim((L+u+.55,-h+v),(L+u+.55,h+v),L+u+1,.59,r'$h_2$')
    for i in [0,1]:line(L+u*i,h+v*i+.07,L+u*i,h+v*i+.56)
    dim((L,h+.48),(L+u,h+v+.48),L+.23,h+v+.55,r'$b$')
    line(s+.44,H+v*.48+.10,s+.44,2.28,ORANGE,1.3)
    ax.text(s+.57,2.28,'Höhensprung',color=ORANGE,weight='bold',va='center',size=10)
    ax.set_aspect('equal')
    ax.axis('off')
    save(fig,'sprungbalken')

def axis(ax,x,ticks=None):
    ax.set_xticks(range(len(x)),[str(i) for i in x])
    ax.set_xlim(-.12,len(x)-.88)
    if ticks is not None:
        ax.yaxis.set_major_locator(FixedLocator(ticks))
        ax.yaxis.set_minor_locator(NullLocator())
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v,p: ('%g'%v).replace('.',',')))
    ax.tick_params(length=0,pad=5)
    ax.grid(axis='y',color=PALE,linewidth=.7)
    ax.set_xlabel('FEM-Trainingsbalken',labelpad=7)

def early():
    root=DATA/'comparison_dual_20261124'
    s=pd.read_csv(root/'static/pipeline_summary.csv')
    m=pd.read_csv(root/'modal/run_results.csv')
    assert set(m[m.Role=='main'].Status)=={'ok'}
    fig,axs=plt.subplots(1,2,figsize=(8.55,3.55))
    fig.subplots_adjust(wspace=.24)
    for k,name,color,mark in zip(('mlp','rbf','pod_mlp','pod_gpr'),('MLP','RBF','POD-MLP','POD-GPR'),
                                  (INK,GRAY,ORANGE,TEAL),('o','^','D','s')):
        a=s[(s.role=='interpolation')&(s.method==k)].set_index('n').sort_index().meanError
        b=m[(m.Role=='main')&(m.Method==k)].groupby('N').MeanError.mean()
        for ax,vals in zip(axs,[a,b]):
            ax.plot(range(len(vals)),vals.values*100,lw=2,marker=mark,color=color,label=name,ms=5)
    for ax,t,vals in zip(axs,['A   Statisches Feld','B   Eigenfrequenzen'],[a,b]):
        ax.set_yscale('log')
        ax.set_title(t,loc='left',size=12,weight='bold',pad=10)
        axis(ax,vals.index,[.5,1,2,5,10,20,50,100] if ax is axs[0] else [.5,1,2,5,10,20,50])
        ax.set_ylim((.42,185) if ax is axs[0] else (.45,58))
    h,l=axs[0].get_legend_handles_labels()
    fig.legend(h,l,ncols=4,loc='upper center',bbox_to_anchor=(.50,1.17),frameon=False)
    save(fig,'einfach')

MODELS=['Baseline','Experts','Shared']
STYLE=[(INK,'o','Rang-MLP'),(ORANGE,'D','Vier Experten'),(TEAL,'s','Moden-MLP')]
def check():
    folder=DATA/'stepped_beam_expert_curve'
    p=pd.read_csv(folder/'predictions.csv')
    key=['nTrain','selection','seed','beam','rank']
    p=p.sort_values(key).reset_index(drop=True)
    ref=pd.read_csv(DATA/'stepped_beam_learningcurve/predictions.csv').sort_values(key).reset_index(drop=True)
    assert p[key].equals(ref[key]) and len(p)==51*576 and not p.duplicated(key).any()
    assert np.allclose(p.Baseline,ref.MultiFidelityMLPHz,rtol=0,atol=1e-6)
    assert np.allclose(p.solidHz,ref.solidHz,rtol=0,atol=1e-8)
    assert set(p.beam)==set(range(385,481)) and set(p.seed)=={42,43,44}
    assert (p[MODELS+['solidHz']]>0).all().all()
    e=(p[MODELS].div(p.solidHz,axis=0)-1).abs()*100
    groups=key[:3]
    b=p[groups+['beam']].join(e).groupby(groups+['beam'])
    av=b.mean()
    summary=pd.read_csv(folder/'summary.csv').set_index(['nTrain','model'])
    assert len(summary)==15
    runs=pd.read_csv(folder/'by_run.csv').set_index(groups+['model'])
    assert len(runs)==153
    for g,block in p.groupby(groups):
        assert len(block)==576
        for model in MODELS:
            z=e.loc[block.index,model].to_numpy().reshape(96,6)
            freq=block[model].to_numpy().reshape(96,6)
            row=runs.loc[(*g,model)]
            metrics=[z.mean(),np.sort(z.ravel())[547],z.max(),(z.max(1)<=1).sum(),(np.diff(freq,axis=1)<0).any(1).sum()]
            assert np.allclose(row[['mapePct','p95Pct','maxPct','allSixWithin1Pct','unsortedBeams']],metrics,atol=1e-9,rtol=0)
    for (n,m),row in summary.iterrows():
        a=runs.xs((n,m),level=('nTrain','model'))
        assert len(a)==row.nRuns==(3 if n==384 else 12)
        for field in ('mapePct','p95Pct','allSixWithin1Pct','unsortedBeams'):
            assert abs(a[field].mean()-row[field])<1e-10
        assert np.allclose([a.mapePct.min(),a.mapePct.max(),a.maxPct.max()],[row.minMapePct,row.maxMapePct,row.maxPct],rtol=0,atol=1e-10)
    print('Alle 88 128 Vorhersagen neu ausgewertet. 153 Laufwerte und 15 Zusammenfassungen stimmen.')
    out=[]
    for n,z in av.groupby(level=0):
        a=z.groupby(level=[1,2]).mean()
        b=z.groupby(level='beam').mean()
        out.append([n,len(a),int((a.Shared<a.Baseline).sum()),int((a.Experts<a.Baseline).sum()),
                    int((a.Shared<a.Experts).sum()),int((b.Shared<b.Experts).sum()),
                    int((a.Shared<summary.loc[(384,'Baseline'),'mapePct']).sum())])
    wins=pd.DataFrame(out,columns=['N','runs','shared_lt_base','experts_lt_base','shared_lt_experts','beams_shared_lt_experts','shared_lt_base384'])
    print(wins.to_string(index=False))
    # Paired, stratified bootstrap of test beams, holding the fitted networks fixed.
    group=ref.groupby('beam').group.first().reindex(range(385,481)).to_numpy()
    assert [int((group==j).sum()) for j in [1,2,3]]==[32,32,32]
    rng=np.random.default_rng(20261212)
    take=np.concatenate([rng.choice(np.flatnonzero(group==j),(10000,32),replace=True) for j in (1,2,3)],axis=1)
    records=[]
    for n,z in av.groupby(level=0):
        b=z.groupby(level='beam').mean().reindex(range(385,481))
        for u,v in [('Shared','Baseline'),('Experts','Baseline'),('Shared','Experts')]:
            diff=(b[u]-b[v]).to_numpy()
            low,high=np.quantile(diff[take].mean(axis=1),[.025,.975])
            records.append([n,u,v,diff.mean(),low,high])
    bs=pd.DataFrame(records,columns=['N','model','reference','difference_pp','q025','q975'])
    bs.to_csv(HERE/'bootstrap.csv',index=False)
    print(bs.round(5).to_string(index=False))
    wins.to_csv(HERE/'paarvergleich.csv',index=False)
    table=[]
    for n in (24,48,96,192,384):
        for i,model in enumerate(MODELS):
            r=summary.loc[(n,model)]
            row=[str(n) if i==0 else '',STYLE[i][2],fmt(r.mapePct),fmt(r.minMapePct)+'--'+fmt(r.maxMapePct),
                 fmt(r.p95Pct),fmt(r.maxPct),fmt(r.allSixWithin1Pct,1),fmt(r.unsortedBeams,1)]
            if r.mapePct==summary.loc[n].mapePct.min():
                row[2]=r'\best{'+row[2]+'}'
            table.append(' & '.join(row)+r' \\')
        if n!=384:table.append(r'\midrule')
    (HERE/'kapitel/kurvendaten.tex').write_text('\n'.join(table)+'\n',encoding='utf-8')
    return summary,runs,e,p

def curves(summary,runs,e,p):
    fig,axs=plt.subplots(2,2,figsize=(8.6,6.65))
    fig.subplots_adjust(wspace=.22,hspace=.51)
    x=[24,48,96,192,384]
    for ax,(field,title) in zip(axs.flat,[('mapePct','A   Mittlerer Fehler (%)'),('p95Pct','B   95. Perzentil (%)'),
                               ('allSixWithin1Pct','C   Alle sechs innerhalb 1 %'),('unsortedBeams','D   Mit Rangvertauschung')]):
        for i,(m,(c,s,label)) in enumerate(zip(MODELS,STYLE)):
            a=summary.xs(m,level='model').loc[x]
            var=runs.xs(m,level='model').groupby('nTrain')[field]
            xx=np.arange(5)+(i-1)*.045
            ax.plot(xx,a[field],lw=1.85,ms=5,marker=s,color=c,label=label,zorder=3)
            ax.vlines(xx,var.min().loc[x],var.max().loc[x],color=c,lw=1.35,alpha=.72)
        ax.set_title(title,loc='left',fontsize=11.6,pad=9,weight='bold')
        axis(ax,x)
        if field=='allSixWithin1Pct':
            ax.set_ylim(0,99)
            ax.set_yticks([0,24,48,72,96])
        elif field=='mapePct':
            ax.axhline(.7174167959,color=GRAY,lw=1,ls=(0,(3,3)))
            ax.text(4,.73,'1D',va='bottom',ha='right',size=9,color=GRAY)
        if ax in axs[0]:
            ax.set_xlabel('')
    h,l=axs[0,0].get_legend_handles_labels()
    fig.legend(h,l,ncols=3,loc='upper center',bbox_to_anchor=(.5,1.012),frameon=False,fontsize=11)
    fig.text(.085,-.067,'C und D zählen Balken von 96. Linien zeigen Mittelwerte, senkrechte Striche die Spannweite',fontsize=9,color=GRAY)
    fig.text(.085,-.095,'über 12 Läufe je Stufe bzw. 3 bei 384 Balken. Die gestrichelte Linie in A zeigt das 1D-Modell.',fontsize=9,color=GRAY)
    save(fig,'Lernkurven',True)
    sel=(p.nTrain==384)
    d=e.loc[sel].groupby(p.loc[sel,'beam']).mean()
    d=d.sort_values('Baseline')
    fig,ax=plt.subplots(figsize=(8,2.9))
    for m,(c,s,label) in zip(MODELS,STYLE):
        ax.scatter(range(1,97),d[m],color=c,marker=s,s=16,label=label,alpha=.87,linewidths=0)
    ax.set_xlim(0,97)
    ax.set_ylim(bottom=0)
    ax.set_yticks(np.arange(0,d.max().max()+.13,.25))
    ax.set_xticks([1,16,32,48,64,80,96])
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v,p: ('%g'%v).replace('.',',')))
    ax.grid(axis='y',color=PALE)
    ax.tick_params(length=0)
    ax.set_ylabel('MAPE je Balken (%)')
    ax.set_xlabel('Testbalken, nach Fehler des Rang-MLP geordnet',labelpad=8)
    ax.legend(loc='upper left',ncols=3,frameon=False,fontsize=9.6)
    save(fig,'fehler')
    print('Worst per beam',d.idxmax().to_dict(),d.max().to_dict())
    print('Worst single shared at',p.loc[e.loc[sel].Shared.idxmax()].to_dict())

if __name__=='__main__':
    beam()
    early()
    if '--grundlagen' not in sys.argv:
        curves(*check())
