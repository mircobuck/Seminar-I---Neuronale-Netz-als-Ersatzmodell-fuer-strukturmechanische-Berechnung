"""Verify the RBF study outputs and write the German report and figures."""
import csv
import math
import sys
from pathlib import Path
from collections import defaultdict
from statistics import median, mean

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import Normalize
from matplotlib.patches import Rectangle
import numpy as np


def read(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        return list(csv.DictReader(stream))


def de(value, digits=2):
    return f"{float(value):.{digits}f}".replace(".", ",")


def main(out):
    out = out.resolve()
    matlab_folder = out.name.replace("'", "''")
    picks = read(out / "selected_by_size.csv")
    configs = read(out / "configuration_summary.csv")
    runs = read(out / "run_results.csv")
    methods = {r.get("CenterSelection", "training_rows") for r in runs}
    if methods == {"kmeans"}:
        center_description = ("k-Means gruppiert die standardisierten Trainingsbalken. Je Gruppe dient der "
                   "Trainingsbalken mit dem kleinsten Abstand zur Gruppenmitte als RBF-Zentrum. "
                   "Drei k-Means++-Starts mit separatem Startwert 42 halten die Zentren über die Netz-Seeds konstant.")
        reproduction = "Im Ordner `Code v2` zuerst in MATLAB ausführen."
    elif methods == {"training_rows"}:
        center_description = "Die damalige Studie wählte gleichmäßig verteilte Zeilenindizes der Trainingsmenge als Zentren."
        reproduction = "Für diese historische Zentrenwahl den Projektstand `cbbc0259` im Ordner `Code v2` verwenden."
    else:
        raise ValueError(f"Unerwartete Zentrenauswahl im Studienraster: {methods}")
    full, = read(out / "amortisation_gesamtsuche.csv")
    keyed = {r["Id"]: r for r in runs}
    sizes = [12, 24, 48, 96, 192, 384]
    assert [int(r["N"]) for r in picks] == sizes
    expected = {(n, min(k,n), s, seed) for n in sizes for k in (8,16,32,64,128)
                for s in (.5,1,2) for seed in (42,43,44)}
    assert len(keyed) == len(expected) == 216
    assert {(int(r["N"]),int(r["K"]),float(r["Sigma"]),int(r["Seed"])) for r in runs} == expected
    assert len(configs) == 72
    freq = defaultdict(list)
    modes = defaultdict(list)
    with (out / "test_frequencies.csv").open(newline="", encoding="utf-8-sig") as file:
        for r in csv.DictReader(file):
            e = 100*abs(float(r["RbfHz"])-float(r["FemHz"]))/float(r["FemHz"])
            assert math.isclose(e,float(r["ErrorPct"]),abs_tol=1e-8)
            freq[r["Id"]].append(e)
            modes[(r["Id"],int(r["Rank"]))].append(e)
    assert set(freq) == set(keyed)
    for key, errors in freq.items():
        assert len(errors)==384
        assert math.isclose(median(errors),float(keyed[key]["TestMedianPct"]),abs_tol=1e-8)
        assert math.isclose(sorted(errors)[364],float(keyed[key]["TestP95Pct"]),abs_tol=1e-8)
    cost = read(out.parent/"modal_mlp128_val64_20261206"/"amortisation_architektursuche.csv")[-1]
    for field in ("TrainFemSec","ValidationFemSec"):
        assert math.isclose(float(cost[field]),float(full[field]),abs_tol=1e-5)
    win = min(configs,key=lambda r: tuple(float(r[k]) for k in ("mean_ValP95Pct","mean_ValMedianPct","N","K","Sigma")))
    best_ids=[r["Id"] for r in runs if all(r[k]==win[k] for k in ("N","K","Sigma"))]
    assert len(best_ids)==3
    by_rank=[]
    for rank in range(1,7):
        samples=[modes[(key,rank)] for key in best_ids]
        assert all(len(s)==64 for s in samples)
        by_rank.append((mean(median(s) for s in samples),mean(sorted(s)[60] for s in samples)))
    for p in picks:
        candidates=[r for r in configs if r["N"]==p["N"]]
        selected=min(candidates,key=lambda r: tuple(float(r[k]) for k in ("mean_ValP95Pct","mean_ValMedianPct","K","Sigma")))
        assert (selected["K"],selected["Sigma"])==(p["K"],p["Sigma"])
        denom=float(p["FemSingleSec"])-float(p["RbfSingleSec"])
        fixed=sum(float(p[k]) for k in ("TrainFemSec","FitSecSeed42","LoadSec"))
        assert math.ceil(fixed/denom)==int(p["BreakEvenFixed"])
    assert math.ceil(float(full["TotalSec"])/(float(full["FemSingleSec"])-float(full["RbfSingleSec"])))==int(full["BreakEven"])
    assert (win["N"],win["K"],win["Sigma"])==(full["N"],full["K"],full["Sigma"])
    fem=float(win["FemSingleSec"]); single=float(win["RbfSingleSec"])
    fixed=sum(float(win[k]) for k in ("TrainFemSec","FitSecSeed42","LoadSec"))
    fig,axes=plt.subplots(2,3,figsize=(11.5,7.3),layout="constrained")
    norm=Normalize(0,max(float(r["mean_ValP95Pct"]) for r in configs))
    for ax,p in zip(axes.flat,picks,strict=True):
        frame=[r for r in configs if r["N"]==p["N"]]
        centers=sorted({int(r["K"]) for r in frame})
        sigmas=[0.5,1.0,2.0]
        grid=np.empty((len(centers),3))
        for r in frame:
            grid[centers.index(int(r["K"])),sigmas.index(float(r["Sigma"]))]=float(r["mean_ValP95Pct"])
        heat=ax.imshow(grid,cmap="Blues",norm=norm,aspect="auto",interpolation="nearest")
        for (i,j),val in np.ndenumerate(grid):
            ax.text(j,i,de(val,1),ha="center",va="center",color="white" if norm(val)>.59 else "#14213d")
        i=centers.index(int(p["K"])); j=sigmas.index(float(p["Sigma"]))
        ax.add_patch(Rectangle((j-.48,i-.48),.96,.96,fill=False,edgecolor="#cf5c22",linewidth=2.8))
        ax.set_xticks(range(3),["0,5","1","2"]); ax.set_yticks(range(len(centers)),centers)
        ax.set(xlabel="Gaußbreite σ",ylabel="Zentren K",title=p["N"]+" Trainingsbalken")
    fig.colorbar(heat,ax=axes,label="Mittleres Validierungs-P95 (%)",shrink=.83)
    fig.suptitle("Validierungsfehler aller 72 Konfigurationen",fontsize=16,fontweight="bold")
    fig.savefig(out/"validierung_zentren_gaussbreite.png",dpi=180); plt.close(fig)
    fig,ax=plt.subplots(figsize=(8.8,4.6),layout="constrained")
    x=np.arange(len(sizes))
    for col,name,color,marker in [("mean_TestP95Pct","P95 im Test","#2668AC","o"),
                                   ("mean_TestMedianPct","Median im Test","#D76831","s")]:
        ys=[float(r[col]) for r in picks]
        ax.plot(x,ys,marker=marker,label=name,color=color,linewidth=2.2)
    ax.set_xticks(x, sizes); ax.set(xlabel="FEM-Trainingsbalken",ylabel="Relativer Frequenzfehler (%)",ylim=(0,None))
    ax.grid(axis="y",alpha=.22); ax.legend(frameon=False); fig.savefig(out/"fehler_nach_trainingsumfang.png",dpi=180); plt.close(fig)
    fig,ax=plt.subplots(figsize=(9,4.7),layout="constrained")
    max_q=math.ceil(1.35*max(int(full["BreakEven"]),int(win["BreakEvenFixed"]))/100)*100
    q=np.arange(max_q+1)
    ax.plot(q,fem*q/60,label="Klassische FEM",color="#263653",linewidth=2.4)
    for intercept,threshold,color,label in [(fixed,int(win["BreakEvenFixed"]),"#2673B7","RBF mit vorgegebener Konfiguration"),
                                          (float(full["TotalSec"]),int(full["BreakEven"]),"#BB5424","RBF einschließlich Modellsuche")]:
        ax.plot(q,(intercept+single*q)/60,label=label,color=color,linewidth=2.5)
        ax.scatter(threshold,threshold*fem/60,color=color,zorder=3)
        ax.annotate(f"{threshold} Balken",(threshold,threshold*fem/60),xytext=(5,8),textcoords="offset points",color=color)
    ax.set(xlabel="Neue Balken mit je sechs Eigenfrequenzen",ylabel="Kumulierte Rechenzeit (min)",xlim=(0,max_q),ylim=(0,None))
    ax.grid(axis="y",alpha=.22); ax.legend(frameon=False,loc="upper left")
    fig.savefig(out/"amortisation_rbf_fem.png",dpi=180); plt.close(fig)
    msel=[r for r in read(out.parent/"modal_mlp128_val64_20261206"/"breitenvergleich.csv") if r["SelectedAcrossWidthsOverall"].lower() in ("true","1")][0]
    lines=["# RBF oder FEM für die ersten sechs Eigenfrequenzen?", "",
       f"Das niedrigste mittlere Validierungs-P95 ({de(win['mean_ValP95Pct'])} %) erreicht das RBF-Netz mit {win['N']} Trainingsbalken, {win['K']} Zentren und σ = {de(win['Sigma'],1)}. Auf 64 separaten Testbalken erreicht es {de(win['mean_TestMedianPct'])} % Medianfehler und {de(win['mean_TestP95Pct'])} % P95. Die Test-P95 der drei Seeds reichen von {de(win['min_TestP95Pct'])} % bis {de(win['max_TestP95Pct'])} %.", "",
       "## Genauigkeit und Kosten nach Trainingsumfang", "",
       "Jede Zeile verwendet die durch Validierung gewählte Kombination aus Zentrenzahl K und Gaußbreite σ. Die Fehler sind Mittel der drei Einzelnetz-Kennzahlen. Zeiten und Amortisation der festen Konfiguration gelten für Seed 42.", "",
       "| Trainingsbalken | K | σ | Val-P95 (%) | Testmedian (%) | Test-P95 (%) | FEM-Daten (min) | Fit (s) | Einzelvorhersage (ms) | Ab neuen Balken, Daten vorhanden | Ab neuen Balken, inkl. FEM-Daten |",
       "|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for r in picks:
        vals=[r["N"],r["K"],de(r["Sigma"],1),de(r["mean_ValP95Pct"]),de(r["mean_TestMedianPct"]),de(r["mean_TestP95Pct"]),
              de(float(r["TrainFemSec"])/60),de(r["FitSecSeed42"]),de(1000*float(r["RbfSingleSec"])),r["BreakEvenExisting"],r["BreakEvenFixed"]]
        lines.append("| "+" | ".join(vals)+" |")
    widths_selected=", ".join(de(r["Sigma"],1) for r in picks)
    if len({r["Sigma"] for r in picks})==1:
        width_result=f"Bei allen sechs Trainingsgrößen wählt die Validierung σ = {de(win['Sigma'],1)}."
    else:
        width_result=f"Mit steigender Trainingsgröße wählt die Validierung nacheinander σ = {widths_selected}."
    if float(win["Sigma"])==2:
        width_result+=" Die gewählte Breite liegt am oberen Rand des untersuchten Rasters. Die Studie lässt offen, wie sich größere Breiten auswirken."
    lines+=["",width_result,"","![Testfehler nach Trainingsumfang](fehler_nach_trainingsumfang.png)","",
        "Die sechs Teilgrafiken zeigen, wie sich Zentrenzahl und Gaußbreite bei gleicher Trainingsmenge auswirken. Der orange Rahmen markiert die Wahl der Validierung für die jeweilige Trainingsgröße.","",
        "![Vergleich aller 72 RBF-Konfigurationen](validierung_zentren_gaussbreite.png)","",
        "### Testfehler des ausgewählten Netzes je Frequenzrang","",
        "Je Rang und Seed liegen 64 FEM-Vergleiche vor. Die Tabelle mittelt die Kennzahlen der drei Seeds.","",
        "| Frequenzrang | Median (%) | P95 (%) |","|---:|---:|---:|",
        *[f"| {rank} | {de(m)} | {de(p)} |" for rank,(m,p) in enumerate(by_rank,1)],
        "","## Zeitvergleich und Amortisation","",
        f"Ein neuer Balken dauert mit der klassischen FEM {de(fem)} s, mit dem ausgewählten geladenen RBF-Netz im Mittel {de(1000*single)} ms. Das ergibt bei dieser Fallmischung den Faktor {de(fem/single,0)}. Ein gemeinsamer Aufruf für zwölf Balken benötigt {de(1000*float(win['RbfBatch12Sec']))} ms, die zwölf seriellen FEM-Lösungen zusammen {de(win['FemSeq12Sec'])} s.","",
        "Die Schwelle ist die erste ganze Zahl neuer Einzelanfragen, bei der die anfänglichen Kosten durch die eingesparte Zeit gedeckt sind. Sie ergibt sich aus dem aufgerundeten Quotienten aus Vorlaufzeit und eingesparten Sekunden je Balken. Ein Aufruf liefert alle sechs Frequenzen.","",
        f"- **Vorgegebene Konfiguration**. {de(float(win['TrainFemSec'])/60)} min für die verwendeten FEM-Trainingsfälle, {de(win['FitSecSeed42'])} s für einen Fit und {de(win['LoadSec'])} s für einmaliges Laden ergeben {de(fixed/60)} min Vorlauf. Die Schwelle liegt bei **{win['BreakEvenFixed']}** neuen Balken. Mit vorhandenen Referenzen zählen nur Fit und Laden, entsprechend **{win['BreakEvenExisting']}** neuen Balken.",
        f"- **Komplette Suche**. Einmalig {de(float(full['TrainFemSec'])/60)} min für 384 FEM-Trainingsfälle und {de(float(full['ValidationFemSec'])/60)} min für 64 FEM-Validierungsfälle, dazu {de(float(full['FitSec'])/60)} min für 216 Fits und {de(full['LoadSec'])} s für das Laden des gewählten Modells. Die {de(float(full['TotalSec'])/60)} min Vorlauf amortisieren sich ab **{full['BreakEven']}** neuen Balken. Sind Trainings- und Validierungsreferenzen bereits vorhanden, liegt die Schwelle der Suche bei **{full['BreakEvenExisting']}** Balken.","",
        "![Kumulierte Rechenzeit von RBF und FEM](amortisation_rbf_fem.png)","","## Versuchsaufbau und Vergleichbarkeit","",
        f"216 MATLAB-Fits, eine Gauß-Schicht, 72 Konfigurationen und Seeds 42, 43, 44. Die Zielzahlen 8, 16, 32, 64 und 128 werden auf die jeweilige Trainingsgröße begrenzt und doppelte Konfigurationen entfernt. Geprüfte Gaußbreiten sind 0,5, 1 und 2 im standardisierten sechsdimensionalen Eingaberaum. {center_description} Adam optimiert die lineare Ausgabe 200 Epochen auf der CPU, mit Lernrate 0,001 und Batchgröße min(32, N). Derselbe Trainingssplit einschließlich Zeilenreihenfolge wie beim MLP, exakt dieselben 64 Validierungs- und dieselben 64 getrennten Testbalken. Die früheren Studien haben diesen Testsplit bereits verwendet.","",
        "Die Auswahl wurde vor der Testauswertung eingefroren. Für jedes Netz werden 384 relative Fehler aus sechs nach Frequenz sortierten Rängen und 64 Balken ausgewertet. Fehler = 100 × |RBF − FEM| / FEM. Das P95 ist der 365. Wert der aufsteigend sortierten Fehler. Auswahl je Trainingsgröße nach kleinstem mittleren Validierungs-P95, danach Validierungsmedian. Die FEM liefert die Referenzfrequenzen.","",
        "Zeitmessung wie beim MLP auf zwölf identischen Benchmarkbalken. Für die FEM liegen zwei serielle Messungen je Fall vor. Für jedes der 72 Seed-42-Netze wurden nach Aufwärmen 30 Einzelmessungen pro Fall sowie 30 gemeinsame 12er-Aufrufe durchgeführt. Die Zeiten pro Einzelbalken sind Mittelwerte der zwölf Fallmediane. FEM- und RBF-Zeiten stammen aus verschiedenen Läufen, die Laptoplast kann abweichen. Die zusätzliche Zehner-Kontrollmessung ergab 15,76 s je FEM-Fall im Mittel. Für die Schwellen gilt der fallgleiche Zwölfer-Benchmark.","",
        "Der Fit umfasst die Modellanpassung einschließlich Skalierung und Zentrumsberechnung. FEM-Datenerzeugung und Laden sind eigene Kostenblöcke. Für jede verwendete Trainings-ID gilt die gemessene FEM-Dauer abzüglich der dokumentierten Windows-Ruhephasen. Vorhandene FEM-Daten wurden wiederverwendet. Die einmaligen Testreferenzen zur Studienprüfung, Benchmarkwiederholungen, Softwareentwicklung und Auswertung sind außerhalb der Amortisationsrechnung. Die Schwellen gelten für neue Fälle mit ähnlicher Fallmischung und werden zusammen mit dem Testfehler interpretiert.","",
        f"Die aktuelle RBF-Studie lief in MATLAB R2025b auf einem AMD Ryzen 5 4500U. Vom Start der Studienaufzeichnung vor dem ersten Fit bis zum Ende der Test- und Zeitmessungen vergingen {de(float(full['ElapsedFromFirstStudyStartSec'])/60,1)} min. Die Fit-Summe von {de(float(full['FitSec'])/60,1)} min geht in die Suchkosten ein. Die bereits früher erzeugten FEM-Referenzen verursachten in diesem Durchlauf keine zusätzliche Solverzeit.","",
        f"Das bereits untersuchte, auf denselben Splits gewählte MLP erreicht {de(msel['mean_TestMedianPct'])} % Testmedian und {de(msel['mean_TestP95Pct'])} % Test-P95. Bei {de(1000*float(msel['MlpMeanSingleSec']))} ms pro neuem Balken liegt seine Schwelle inklusive FEM-Trainingsdaten bei {msel['BreakEvenPairedAwakeDataFitLoad']} Balken, mit kompletter 64/128-Suche bei {cost['BreakEven']}.","","## Daten und Reproduktion","",
        "[Alle 72 Konfigurationen](configuration_summary.csv) · [216 Einzelnetze](run_results.csv) · [FEM- und RBF-Frequenzen im Test](test_frequencies.csv) · [Modellwahl und Kosten je Trainingsumfang](selected_by_size.csv) · [Kosten der vollständigen Suche](amortisation_gesamtsuche.csv). Modelle, Fit-Protokolle, Trainings-IDs und Benchmark-Rohzeiten liegen unter `fits/`.","",
        reproduction,"","```matlab","addpath('studies/modal_rbf')",f"out = fullfile('experiments','{matlab_folder}');","runModalRbfGrid(out)","evaluateModalRbfGrid(out)","```","","Anschließend den Bericht erzeugen.","","```powershell",f'py -3.12 studies/modal_rbf/report_rbf.py "experiments/{out.name}"',"```",""]
    (out/"REPORT.md").write_text("\n".join(lines),encoding="utf-8")


if __name__=="__main__":
    main(Path(sys.argv[1]))
