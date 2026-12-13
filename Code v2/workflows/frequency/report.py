"""Create REPORT.md from frozen frequency-study results. Run: python report.py EXPERIMENT"""
import argparse
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FixedLocator, FuncFormatter, NullLocator, MaxNLocator
import numpy as np
import pandas as pd
from scipy.io import loadmat

from frequency_analysis import (analyse, BOOT_SEED, GEOMETRIES, METHODS, MODELS, POINTS,
                                SIZES, SPLITS, VARIANTS, require)

GEO = {"uniform": "Gleichförmiger Balken", "stepped": "Sprungbalken"}
SPLIT = {"main": "Haupttest", "gap": "Enge Frequenzabstände", "extra": "Extrapolation"}
VAR = {"direct": "Direkt", "scaled": "Skaliert", "mf": "1D-Korrektur", "modes": "Mit Moden"}
NAME = {"mlp": "MLP", "rbf": "RBF mit Ridge", "pod_mlp": "POD + MLP", "pod_gpr": "POD + GPR",
        "gpr": "GPR", "beam": "1D pur", "mean": "Mittlere Korrektur", "linear": "Lineare Korrektur",
        "shared": "Gemeinsames Netz", "experts": "Vier Experten"}
COLORS = dict(zip(NAME, ["#205f9b", "#bb5026", "#008378", "#a14c87", "#633eb6",
                         "#27384d", "#8d6405", "#6e777f", "#27384d", "#8d6405"]))
LINE = dict(zip(NAME, ["o", "D", "s", "^", "v", "x", "P", ">", "x", "P"]))
INK = "#203248"
GRID = "#dfe6ed"


def de(value, precision=3):
    if not np.isfinite(value):
        return "–"
    return f"{value:.{precision}f}".replace(".", ",")


def label(m, v):
    return NAME[m]+" · "+VAR[v] if m in METHODS else NAME[m]


def table(columns, rows, left=1):
    text = ["| "+" | ".join(columns)+" |", "|"+"---|"*left+"---:|"*(len(columns)-left)]
    for row in rows:
        require(len(columns) == len(row), f"Invalid Markdown row {row}")
        text.append("| "+" | ".join(str(x).replace("|", "∣").replace("\n", " ") for x in row)+" |")
    return "\n".join(text)


def style(ax):
    ax.set_axisbelow(True)
    ax.tick_params(length=0, pad=6, labelsize=10, colors=INK)
    for spine in ax.spines.values():
        spine.set_visible(False)


def plot_curves(figures, summary):
    main = summary[summary.split == "main"]
    for g in GEOMETRIES:
        fig, axes = plt.subplots(2, 2, figsize=(13.2, 9.5))
        fig.subplots_adjust(left=.085, bottom=.08, top=.855, right=.97, wspace=.23, hspace=.45)
        fig.text(.045, .95, GEO[g]+"   /   Wie verändert sich der Fehler mit der Datenmenge?",
                 color=INK, fontsize=18, weight="bold")
        fig.text(.045, .91, "Haupttest mit 384 Balken   ·   MAPE in %   ·   Je Diagramm eigene logarithmische Skala",
                 color=INK, fontsize=12)
        for ax, v in zip(axes.flat, VARIANTS):
            style(ax)
            ax.set_title(VAR[v], loc="left", fontsize=13, weight="bold", color=INK, pad=9)
            block = main[(main.geometry == g) & (main.variant == v)]
            for m in NAME:
                group = block[block.method == m].sort_values("nTrain")
                if group.empty:
                    continue
                ax.plot(np.arange(5), group.mapePct, color=COLORS[m], marker=LINE[m],
                        markersize=5, linewidth=1.9, linestyle="-" if m in METHODS else "--",
                        label=NAME[m])
            ax.set_xticks(np.arange(5), SIZES)
            ax.set_xlabel("Trainingsbalken", color=INK)
            lo, hi = block.mapePct.min(), block.mapePct.max()
            if lo > 0:
                ax.set_yscale("log")
                pad = max(.14, .08*np.log(hi/lo))
                bounds = lo*np.exp(-pad), hi*np.exp(pad)
                ax.set_ylim(*bounds)
                ticks = [a*10.**p for p in range(-9, 10) for a in (1, 1.5, 2, 3, 5, 7)
                         if bounds[0] <= a*10.**p <= bounds[1]]
                if len(ticks) < 3:
                    ticks = np.geomspace(*bounds, 4)
                ax.yaxis.set_major_locator(FixedLocator(ticks[::max(1, int(np.ceil(len(ticks)/7)))]))
                ax.yaxis.set_minor_locator(NullLocator())
            ax.yaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:.3g}".replace(".", ",")))
            ax.grid(axis="y", color=GRID)
            ax.legend(loc="center left", bbox_to_anchor=(1.03, .5), frameon=False,
                      fontsize=9, handlelength=2, labelcolor=INK, borderaxespad=0)
            bbox = ax.get_position()
            ax.set_position([bbox.x0, bbox.y0, bbox.width*.72, bbox.height])
        fig.savefig(figures/f"learning_{g}.png", dpi=155, bbox_inches="tight", pad_inches=.25)
        plt.close(fig)


def plot_contrasts(figures, contrasts):
    fig, axes = plt.subplots(2, 3, figsize=(14.5, 7.7))
    fig.subplots_adjust(left=.115, bottom=.115, top=.78, right=.97, wspace=.25, hspace=.54)
    fig.text(.035, .945, "Was bringen Skalierung, 1D-Modell und Modeninformation?",
             color=INK, fontsize=18, weight="bold")
    fig.text(.035, .892, "Änderung der MAPE in Prozentpunkten bei 384 Trainingsbalken   ·   Negativ bedeutet geringerer Fehler",
             color=INK, fontsize=12)
    for i, g in enumerate(GEOMETRIES):
        for j, (a, b) in enumerate(zip(VARIANTS, VARIANTS[1:])):
            ax = axes[i, j]
            style(ax)
            ax.set_title(VAR[a]+"  →  "+VAR[b], color=INK, fontweight="bold", fontsize=11, pad=10)
            ax.grid(axis="x", color=GRID)
            ax.axvline(0, color=INK, lw=1.05)
            group = contrasts[(contrasts.geometry == g) & (contrasts["to"] == b)].set_index("method")
            for k, m in enumerate(METHODS):
                r = group.loc[m]
                color = COLORS[m]
                ax.plot([r.lo95PP, r.hi95PP], [k, k], lw=2.3, color=color)
                ax.plot(r.deltaPP, k, "o", ms=6.5, mec=color,
                        mfc=color if r.pHolm < .05 else "white", mew=1.6)
            ax.set_yticks(range(5), [NAME[m] if not j else "" for m in METHODS])
            ax.set_ylim(4.6, -.65)
            ax.xaxis.set_major_locator(MaxNLocator(4))
            ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:.3g}".replace(".", ",")))
            if not j:
                pos = ax.get_position()
                fig.text(.035, pos.y1+.031, GEO[g], color=INK, fontsize=11, weight="bold")
    fig.text(.035, .034, "Linien zeigen punktweise 95-%-Bootstrap-Intervalle. Gefüllte Punkte markieren p < 0,05 nach Holm-Korrektur.",
             color=INK, fontsize=10)
    fig.savefig(figures/"contrasts.png", dpi=155, bbox_inches="tight", pad_inches=.25)
    plt.close(fig)



def describe(text):
    spec = json.loads(text)
    details = []
    if spec["rank"]:
        details.append(f'POD-Rang {spec["rank"]}')
    if spec["widths"]:
        widths = np.atleast_1d(spec["widths"])
        details.append("versteckte Neuronen je Schicht "+" + ".join(map(str,widths)))
    if spec["centerFraction"]:
        details.append(f'Zentrenanteil {de(100*spec["centerFraction"],0)} %')
        details.append(f'Breite {de(spec["width"],0)}')
    if spec["kernel"]:
        details.append({"ardmatern52":"ARD-Matérn 5/2",
                        "ardsquaredexponential":"ARD-Gaußkern"}[spec["kernel"]])
        details.append(f'σ = {de(spec["sigma"],4)}')
    return ", ".join(details)


def optimizer_section(folder, winners):
    """Distinguish a failed candidate in screening from a selected fit at its limit."""
    settings = pd.read_csv(folder/"costs.csv")
    cv = pd.read_csv(folder/"validation.csv")
    final = pd.read_csv(folder/"fit_status.csv")
    keys = ["geometry", "method", "variant", "nTrain", "selection", "candidate"]
    chosen = cv.merge(settings[keys+["id"]], on=keys, validate="m:1")
    rows = []
    details = []
    for geometry, (method, variant) in winners.items():
        ids = settings.loc[(settings.geometry == geometry) & (settings.nTrain == 384) &
                           (settings.method == method) & (settings.variant == variant), "id"]
        require(len(ids) == 1, "Expected one setting per selected full model")
        status = [chosen.loc[chosen.id == ids.iloc[0], "minFlag"],
                  final.loc[final.id == ids.iloc[0], "minFlag"]]
        require(len(status[0]) == 4*len(status[1]), "Incomplete optimizer records")
        counts = [f"{(s <= 0).sum()} von {s.count()}" if s.count() else "ohne Optimierer"
                  for s in status]
        rows.append([GEO[geometry], label(method, variant), *counts])
        if method == "gpr" and (status[1] <= 0).any():
            path = folder/"models"/(ids.iloc[0]+".mat")
            model = loadmat(path, variable_names=["r"], simplify_cells=True)["r"]["nets"]
            flags = np.asarray(model["flag"]).ravel()
            require(len(flags) == 6 and np.nanmin(flags) == status[1].iloc[0],
                    "Per-rank GP status differs from the training log")
            affected = [str(i+1) for i in np.flatnonzero(flags <= 0)]
            ranks = ("den Frequenzrang "+affected[0] if len(affected) == 1 else
                     "die Frequenzränge "+", ".join(affected[:-1])+" und "+affected[-1])
            details.append(f"**{GEO[geometry]}** · Beim ausgewählten GPR betraf dies im letzten "
                           f"Training {ranks}. Das Modell blieb nach der Auswahl "
                           "unverändert. Die Testfehler gelten für diese Anpassung unter den "
                           "festgelegten Optimierungsgrenzen.")
    failures = cv[cv.status == "failed"]
    notes = []
    if not failures.empty:
        notes = ["### Ausgeschlossene Kandidaten",
                 "Sobald ein Fold fehlschlug, schied die Konfiguration für diese Geometrie, "
                 "Trainingsgröße und Auswahl aus. Die betroffenen Balken blieben in der Studie.",
                 table(["Geometrie", "Variante", "N", "Auswahl", "Kandidat", "Start", "Fold", "Fehler"],
                       [[GEO[r.geometry], label(r.method, r.variant), r.nTrain, r.selection, r.candidate,
                         r.seed, r.fold, str(r.message).split()[0]] for r in failures.itertuples()], left=2)]
    return [*notes, "### Optimierungsstatus der ausgewählten Modelle bei N = 384",
            "Die Tabelle zählt nur die gewählte Konfiguration. Pro Fold und Start sowie pro "
            "abschließendem Start zählt jeweils der kleinste Status über alle Teilmodelle. "
            "Ein Wert ≤ 0 kennzeichnet einen Lauf ohne bestätigte Konvergenz. "
            "Berechenbare Vorhersagen dieser Läufe bleiben in den Fehlermaßen enthalten.",
            table(["Geometrie", "Modell", "Status ≤ 0 in der Validierung",
                   "Status ≤ 0 im abschließenden Training"], rows, left=2), *details]


def winners_section(picks, options):
    lines = ["## Auswahl allein über die Kreuzvalidierung",
             "Vor dem Haupttest entscheidet für jede Geometrie, Trainingsgröße und Auswahl "
             "das kleinste mittlere Validierungs-MAPE unter den 20 abgestimmten Verfahren. "
             "Bei Gleichstand folgen P95 und Kandidatennummer. Die fünf festen Kontrollen stehen "
             "außerhalb dieser Auswahl. Alle folgenden Siegerangaben beziehen sich auf dieses Kriterium."]
    top = picks[(picks.split == "main") & (picks.nTrain == 384)]
    winners = {}
    for g in GEOMETRIES:
        subset = top[top.geometry == g]
        row = subset.iloc[0]
        winners[g] = (row.method, row.variant)
        desc = options.loc[(options.method == row.method) &
                           (options.candidate == row.candidate), "description"]
        require(len(desc) == 1, f"Missing parameters for {row.method} candidate {row.candidate}")
        lines.append(f"**{GEO[g]} · {label(row.method, row.variant)}.** "
                     f"Bei 384 Trainingsbalken fiel die Wahl auf Kandidat {int(row.candidate)} "
                     f"({describe(desc.iloc[0])}). Der mittlere Fehler betrug in der Validierung "
                     f"{de(row.cvMapePct)} % und im Haupttest **{de(subset.mapePct.mean())} %**. "
                     f"Das mittlere P95 im Haupttest lag bei {de(subset.p95Pct.mean())} %, "
                     f"der größte Einzelfehler bei {de(subset.maxPct.max())} %.")
    # Equal weight per selection, including when a neural and a deterministic winner alternate.
    selected = (picks.groupby(["geometry", "nTrain", "selection", "split"], as_index=False)
                [["cvMapePct", "mapePct"]].mean().groupby(["geometry", "nTrain", "split"]).mean())
    rows = []
    for g in GEOMETRIES:
        for n in SIZES:
            means = selected.loc[(g, n)]
            rows.append([GEO[g], n, de(means.loc["main", "cvMapePct"])] +
                        [de(means.loc[s, "mapePct"]) for s in SPLITS])
    lines.append("Beim Vergleich der Auswahlregel über die Trainingsgrößen zählt jede Teilmenge "
                 "gleich, auch wenn sie unterschiedlich viele Netzstarts hat. Die eingesetzten "
                 "Verfahren dürfen hier zwischen Teilmengen wechseln. Alle Werte sind MAPE in Prozent.")
    lines.append(table(["Geometrie", "N", "Validierung", "Haupttest", "Enge Abstände", "Extrapolation"], rows))
    return lines, winners


def conclusions(summary, contrasts, mesh, winners):
    full = summary[(summary.split == "main") & (summary.nTrain == 384)]
    score = full.set_index(["geometry", "method", "variant"]).mapePct
    lines = ["## Fazit für 384 Trainingsbalken je Geometrie"]
    for g, (method, variant) in winners.items():
        s = full[(full.geometry == g) & (full.method == method) & (full.variant == variant)].iloc[0]
        count = de(s.allSixWithin1Pct, 0 if s.nRuns == 1 else 1)
        lines.append(f"**{GEO[g]}** · Das vor dem Haupttest ausgewählte Modell "
                     f"**{label(method,variant)}** erreichte {de(s.mapePct,4)} % mittleren absoluten "
                     f"relativen Fehler gegenüber {de(score[g,'beam','mf'],4)} % für das reine "
                     f"1D-Modell. Bei {count} von 384 Balken lagen alle sechs Frequenzen "
                     f"innerhalb von 1 % der 3D-Referenz.")
    modes = contrasts[contrasts["to"] == "modes"]
    better = modes.deltaPP < 0
    significant = (better & (modes.pHolm < .05)).sum()
    if significant == len(modes):
        lines.append("**Modeninformation half bei allen fünf Regressionsverfahren und beiden "
                     "Geometrien.** Gegenüber der 1D-Korrektur allein sank die MAPE in allen "
                     "zehn Vergleichen. Jeder dieser Unterschiede blieb nach Holm-Korrektur "
                     "über die 30 Hauptvergleiche statistisch signifikant (p < 0,05).")
    else:
        lines.append(f"Mit zusätzlichen 1D-Modenkennungen sank die MAPE gegenüber der reinen "
                     f"1D-Korrektur in {better.sum()} von {len(modes)} Vergleichen. "
                     f"In {significant} davon blieb der Unterschied nach Holm-Korrektur "
                     "statistisch signifikant (p < 0,05).")
    gains = sum(score[g,'pod_'+m,'modes'] < score[g,m,'modes']
                for g in GEOMETRIES for m in ['mlp','gpr'])
    how_often = "in keinem der vier Vergleiche" if gains == 0 else f"in {gains} von 4 Vergleichen"
    lines.append(f"Bei den Modellen mit Modeninformation senkte POD die MAPE {how_often} "
                 "mit dem jeweiligen MLP oder GPR ohne POD. Dieser Vergleich ist deskriptiv. "
                 "Bei Rang sechs bleibt die Zahl der Zielgrößen unverändert.")
    lines.append(f"Die Fehler beziehen sich auf das verwendete 3D-Basisnetz. Bei den 24 Balken "
                 f"der Netzprüfung änderte sich eine Frequenz am selben Rang durch Verfeinerung "
                 f"um bis zu {de(mesh.diffPct.max(),4)} %. Die Übereinstimmung mit dem Basisnetz "
                 "allein erlaubt daher keine gleich genaue Aussage über reale Balken.")
    return lines


def matrix_section(summary, thresholds):
    lines = ["## Lernkurven und vollständiger Modellvergleich",
             "Die Lernkurven verwenden den Haupttest. Jeder Punkt mittelt die Fehler der Einzelmodelle "
             "über Auswahlen und Starts. Gestrichelte Linien markieren feste Kontrollen. "
             "Die Tabellen zeigen für 384 Trainingsbalken MAPE, P95 und den größten Einzelfehler "
             "in Prozent sowie den mittleren absoluten Fehler in Hz. Die letzten zwei Spalten geben "
             "die MAPE der Zusatztests in Prozent an.",
             "„Alle sechs“ zählt Balken mit höchstens 1 % Abweichung auf jedem Rang. "
             "„Invers“ zählt Balken mit mindestens einem absteigenden Frequenzpaar, "
             "„≤ 0“ einzelne nichtpositive Frequenzwerte. Die Anzahlen sind Mittelwerte je Lauf "
             "des Haupttests mit 384 Balken und 2.304 Frequenzwerten. Kein Ergebnis wurde sortiert "
             "oder abgeschnitten. Sternchen kennzeichnen feste Kontrollen."]
    for g in GEOMETRIES:
        lines.extend([f"### {GEO[g]}", f"![Vier Lernkurvenfelder für {GEO[g]}](figures/learning_{g}.png)"])
        block = summary[(summary.geometry == g) & (summary.nTrain == 384)].set_index(["method","variant","split"])
        rows = []
        for m, v in MODELS:
            r = block.loc[(m,v,"main")]
            rows.append([label(m, v)+(" ∗" if m not in METHODS else ""),
                         de(r.mapePct), de(r.p95Pct), de(r.maxPct), de(r.maeHz, 2),
                         de(r.allSixWithin1Pct, 1), de(r.unsortedBeams, 1), de(r.nonpositive, 1),
                         de(block.loc[(m,v,"gap"),"mapePct"]), de(block.loc[(m,v,"extra"),"mapePct"])])
        lines.append(table(["Modell", "MAPE", "P95", "Max.", "MAE (Hz)", "Alle sechs", "Invers",
                            "≤ 0", "Eng", "Extra"], rows))
    lines += ["### Wie viele Trainingsbalken reichen?",
              "Die Einträge nennen die erste untersuchte Trainingsgröße **unter** der jeweiligen "
              "mittleren MAPE im Haupttest. Ein Strich bedeutet, dass keine der fünf Größen genügte. "
              "Das Ergebnis ist deskriptiv. Es setzt weder Monotonie noch eine Garantie für spätere "
              "Einzelfälle voraus. Das reine 1D-Modell braucht keine Trainingsdaten und ist ausgelassen."]
    t = thresholds.set_index(["geometry", "method", "variant", "thresholdPct"])
    rows = []
    for m, v in MODELS:
        if m != "beam":
            rows.append([label(m,v)]+[de(t.loc[(g,m,v,p),"firstN"], 0)
                                        for g in GEOMETRIES for p in POINTS])
    lines.append(table(["Modell"]+[f"{s} {de(p,1)} %" for s in ["Gl.", "Spr."] for p in POINTS], rows))
    return lines


def contrast_section(contrasts, geom):
    lines = ["## Skalierung, 1D-Korrektur und Modeninformation",
             "Ein negativer Unterschied bedeutet, dass die zweite Variante die MAPE senkt. "
             "Die Unterschiede gelten für das Verfahren **einschließlich seiner erneuten "
             "Kandidatenwahl**. Beim Schritt von Direkt zu Skaliert ändern sich gleichzeitig "
             "Eingaben, Zielskalierung und Logarithmierung. Die weiteren Schritte ersetzen "
             "zuerst die Zielreferenz durch die 1D-Frequenz und ergänzen dann die 1D-Modenkennungen.",
             "![Gepaarte Änderungen mit 95-%-Intervallen](figures/contrasts.png)"]
    rows = []
    for g in GEOMETRIES:
        for a,b in zip(VARIANTS,VARIANTS[1:]):
            r = contrasts[(contrasts.geometry == g) & (contrasts["to"] == b)]
            rows.append([GEO[g], VAR[a]+" → "+VAR[b], int((r.deltaPP < 0).sum()),
                         int(((r.deltaPP < 0) & (r.pHolm < .05)).sum()),
                         int(((r.deltaPP > 0) & (r.pHolm < .05)).sum())])
    lines.append("Jede Zeile fasst fünf Regressoren zusammen. Als statistisch auffällig gelten "
                 "hier nur zweiseitige Vergleiche mit Holm-korrigiertem p < 0,05.")
    lines.append(table(["Geometrie", "Vergleich", "Niedrigere MAPE", "Auffällig niedriger", "Auffällig höher"],
                       rows, left=2))
    lines += ["### Wie verändert der Sprung die Vorhersagefehler?",
              "Hier bleiben Modellfamilie und Variante gleich. Je Geometrie werden die Modelle separat "
              "gewählt und angepasst. Die Differenz ist die MAPE des Sprungbalkens minus die des "
              "gleichförmigen Balkens in Prozentpunkten. Die gepaarten Intervalle sind explorativ. "
              "Geometrie, andere Trainingsziele und gegebenenfalls zusätzliche Eingaben wirken gemeinsam."]
    rows = [[label(r.method,r.variant),de(r.mapeAPct),de(r.mapeBPct),de(r.deltaPP),
             f"[{de(r.lo95PP)}, {de(r.hi95PP)}]",r.nPairsBetterB] for r in geom.itertuples()]
    lines.append(table(["Modell", "Gleichförmig (%)", "Sprung (%)", "Differenz", "95-%-Intervall",
                        "Sprung besser von 384"],rows))
    lines += ["### Unsicherheit und Grenzen",
              f"Nur für den Haupttest bei N = 384. Eine Beobachtung ist ein vollständiges Balkenpaar. "
              "Pro Balken wird zuerst über die sechs Ränge und alle Starts gemittelt. "
              f"10.000 Bootstrap-Stichproben (Startwert {BOOT_SEED}) ziehen in jedem Drittel "
              "des Höhenverhältnisses jeweils 128 Paare mit Zurücklegen. Alle Verfahren und "
              "Geometrien erhalten dieselben Ziehungen. Die Grenzen entsprechen den 2,5- und "
              "97,5-Prozent-Quantilen. Die punktweisen Intervalle erfassen die Streuung der "
              "Testfälle bei fest trainierten Modellen. Die Unsicherheit aus einer neuen "
              "Trainingsauswahl bleibt offen.",
              "Für jeden der 30 Variantenvergleiche dient der Mittelwert der gepaarten "
              "Fehlerdifferenzen als Schätzer. Seine Varianz wird über die drei Schichten als "
              "Σ (nₕ/n)² sₕ²/nₕ geschätzt. Die zweiseitigen t-Tests verwenden "
              "Satterthwaite-Freiheitsgrade. Holm korrigiert die 30 p-Werte gemeinsam. "
              "Die Bootstrap-Intervalle sind einzeln berechnet und können daher von der "
              "korrigierten Testentscheidung abweichen. [Alle Schätzwerte und p-Werte](contrasts.csv)"]
    return lines



def details_section(groups, winners):
    lines = ["## Wo entstehen die Fehler?",
             "Für die beiden anhand der Kreuzvalidierung ausgewählten Modelle bei N = 384 "
             "zeigt die Tabelle den Haupttest. Ein Rang oder eine 1D-Familie enthält nur die "
             "betreffenden Frequenzwerte. Die Zahl der Balken und Frequenzen zählt jeden Testfall "
             "einmal. Die Zuordnung nach Familie stammt aus der 1D-Rechnung. In der Nähe einer "
             "Modenkreuzung bleibt offen, ob die 3D-Mode am gleichen Rang physikalisch identisch ist."]
    names = {"family": {"By":"Biegung y","Bz":"Biegung z","T":"Torsion","A":"Axial"},
             "strength": {1:"Sprung stark",2:"Sprung mittel",3:"Sprung schwach"},
             "position": {1:"Sprung nahe Einspannung",2:"Sprung mittig",3:"Sprung nahe freiem Ende"}}
    for g, (m,v) in winners.items():
        subset = groups[(groups.geometry==g) & (groups.method==m) &
                        (groups.variant==v) & (groups.split=="main")]
        rows = []
        for r in subset.itertuples():
            title = f"Rang {r.level}" if r.axis == "rank" else names[r.axis][r.level]
            rows.append([title,r.nPairs,r.nFreq,de(r.mapePct),de(r.p95Pct),de(r.maxPct)])
        lines.append(f"### {GEO[g]} · {label(m,v)}")
        family = subset[subset.axis=="family"].nlargest(1,"mapePct").iloc[0]
        worst = subset[subset.axis=="rank"].nlargest(1,"mapePct").iloc[0]
        lines.append(f"Rang {worst.level} hat mit {de(worst.mapePct)} % die höchste mittlere "
                     f"Rangabweichung. Unter den vertretenen Familien zeigt "
                     f"{names['family'][family.level]} mit {de(family.mapePct)} % den größten mittleren Fehler "
                     f"({family.nFreq} Frequenzwerte).")
        lines.append(table(["Teilmenge","Balken","Frequenzen","MAPE (%)","P95 (%)","Maximum (%)"],rows))
    lines.append("Sprungstärke und Position entsprechen je drei gleich breiten Abschnitten "
                 "von r = h₂/h₁ zwischen 0,30 und 0,95 und α = L₁/L zwischen 0,10 und 0,90. "
                 "Eine kleinere Resthöhe bedeutet einen stärkeren Sprung. "
                 "[Alle Teilgruppen einschließlich der beiden Zusatztests](subgroups.csv)")
    return lines


def gap_section(folder):
    test = pd.read_csv(folder/"test.csv")
    rows = []
    for geometry in GEOMETRIES:
        for split in ("main", "gap"):
            part = test[(test.geometry == geometry) & (test.split == split)]
            row = [GEO[geometry], SPLIT[split], len(part)]
            for prefix in ("beamHz", "solidHz"):
                hz = part[[prefix+str(k) for k in range(1, 7)]].to_numpy()
                smallest = (100*np.diff(hz, axis=1)/hz[:, :-1]).min(axis=1)
                row.append(de(np.median(smallest)))
            rows.append(row)
    return ["### Wie eng liegen die Frequenzen im Zusatztest tatsächlich?",
            "Die Auswahl der 48 Paare beruhte ausschließlich auf 1D-Ergebnissen. "
            "Pro Balken wird die kleinste der fünf benachbarten Frequenzdifferenzen "
            "relativ zur jeweils niedrigeren Frequenz berechnet. Die Tabelle zeigt den "
            "Median dieser Abstände in Prozent. Ein enger 1D-Abstand garantiert weder "
            "eine ebenso enge 3D-Lücke noch eine Modenkreuzung.",
            table(["Geometrie", "Test", "Balken", "Abstand 1D (%)", "Abstand 3D (%)"], rows, left=2)]


def mesh_section(mesh):
    rows = []
    for (g,s), r in mesh.groupby(["geometry","split"],sort=False):
        rows.append([GEO[g],SPLIT[s],len(r),de(r.diffPct.mean()),de(r.diffPct.max()),
                     de(r.matchedDiffPct.max()),de(r.macMatched.min()),int(r.changed.sum()),
                     int(r.ambiguous.sum()),int(r.disagree.sum())])
    return ["## Netzverfeinerung und Modenzuordnung",
            "Für die ersten zwei Haupttestpaare je Sprungstärke und die ersten sechs Paare mit "
            "engen Frequenzabständen wurde das 3D-Netz verfeinert. Die 24 Balken ergeben 144 Ränge. "
            "Der relative Netzunterschied bezieht sich auf das feinere Netz. Die Tabelle vergleicht "
            "zunächst gleiche Ränge, danach eine eindeutige Paarung der jeweils sechs Eigenformen "
            "mit maximaler Summe der MAC-Werte (Modal Assurance Criterion). Grundlage sind "
            "volumengewichtete Verschiebungen an denselben räumlichen Punkten.",
            table(["Geometrie","Test","Ränge","Ø Rang (%)","Max. Rang (%)","Max. MAC-Zuordnung (%)",
                   "Kleinste MAC","Rangwechsel","Unklar","1D ≠ 3D"],rows,left=2),
            "Eine Paarung gilt als unklar bei MAC < 0,90, Vorsprung zur stärksten konkurrierenden "
            "Zuordnung < 0,10, Frequenzabstand < 0,10 %, Dominanz einer 3D-Polarisation < 0,50 "
            "oder abweichender Polarisation zwischen den Netzen. „1D ≠ 3D“ zählt unterschiedliche "
            "Familienkennungen zwischen 1D-Modell und 3D-Basisnetz am gleichen Rang. "
            f"Die Wiederholung auf dem Basisnetz wich höchstens {de(mesh.repeatPct.max(),7)} % "
            "von der gespeicherten Testreferenz ab. Die Prüfung deckt nur sechs Eigenformen "
            "pro Fall ab. Zwei Netzstufen liefern einen Hinweis auf die Diskretisierungsempfindlichkeit. "
            "Ein Konvergenznachweis und eine experimentelle Validierung bleiben offen. "
            "[Einzelwerte](mesh_checks.csv) · [Eigenformen und MAC-Matrizen](mesh_modes.mat)"]


def benchmark_section(bench, winners):
    lines = ["## Aufwand und Einsatzgrenzen",
             "Die Zeitmessungen verwenden 384 Trainingsbalken und bei neuronalen Modellen den Startwert 42. "
             "Die Tabelle zeigt das nach Kreuzvalidierung ausgewählte Modell und die festen Kontrollen. "
             "Die Einzelzeit und die Batchzeit für 384 Balken sind getrennte Messgrößen. "
             "Ein Strich bedeutet, dass die Einzelanfrage gegenüber FEM keinen Zeitvorteil hat. "
             "Nach dem Aufwärmen wurde seriell an zwölf festen Fällen gemessen. "
             "Pro Fall gab es 30 Einzelanfragen und zwei FEM-Läufe. Der typische Zeitwert ist der Median "
             "der zwölf Fallmediane. Die Batchzeit ist der Median dreier Durchläufe. "
             "Für jedes Modell fließen die erforderlichen Vorverarbeitungsschritte aus den SI-Parametern "
             "einschließlich der gegebenenfalls nötigen 1D-Rechnung in die Vorhersagezeit ein."]
    for g,(m,v) in winners.items():
        block = bench[bench.geometry==g].set_index(["method","variant"])
        rows = []
        for key in [(m,v)]+[k for k in MODELS if k[0] not in METHODS]:
            r = block.loc[key]
            rows.append([label(*key),de(r.referenceSeconds,1),de(r.searchSeconds,2),de(r.fitSeconds,3),
                         de(1000*r.loadSeconds,2),de(1000*r.predictSeconds,3),de(r.batchSeconds,3),
                         de(r.femSeconds,2),de(r.modelBytes/1024,1),
                         " / ".join(de(r[col],0) for col in ["breakEvenFit","breakEvenSearch","breakEvenAll"])])
        lines += [f"### {GEO[g]}",table(["Modell","Referenzen (s)","Suche (s)","Fit (s)","Laden (ms)",
                  "Einzel (ms)","Batch (s)","FEM (s)","KiB","Amortisation"],rows)]
    lines.append("Die drei Amortisationszahlen geben die Zahl der Anfragen für die ausgewiesenen "
                 "Kostenstufen an. Die erste berücksichtigt Modellfit und einmaliges Laden, die zweite zusätzlich "
                 "die Suche und die dritte auch die FEM-Trainingsreferenzen. Die jeweilige Summe "
                 "wird durch die Zeitersparnis pro Einzelanfrage geteilt und aufgerundet. "
                 "Für einen mehrfach verwendeten Referenzsatz sind das zugerechnete Gesamtkosten. "
                 "Die Werte hängen von "
                 "der Hardware und der Messumgebung ab. Rechenzeiten aus älteren Referenzläufen "
                 "können unter anderen Bedingungen entstanden sein. [Alle Messungen](benchmark.csv) · "
                 "[Aufwand je Trainingsmenge](costs.csv)")
    return lines


def methods_section():
    return ["## Versuch und Datenherkunft",
            "Verglichen werden die ersten sechs aufsteigend geordneten Eigenfrequenzen eingespannter "
            "Balken. Zwei Geometrien bilden ein Paar mit gleicher Länge L, Breite b, Anfangshöhe h₁, "
            "Elastizitätsmodul E, Querkontraktionszahl ν und Dichte ρ. Beim Sprungbalken fällt die "
            "Höhe nach dem ersten Abschnitt L₁ von h₁ auf h₂. Dabei liegt das Höhenverhältnis "
            "r = h₂/h₁ zwischen 0,30 und 0,95 und die Sprungposition α = L₁/L zwischen 0,10 und 0,90. "
            "Für den gleichförmigen Balken gilt h₂ = h₁. "
            "Alle Zielwerte stammen aus der 3D-FEM. Das günstigere 1D-Modell kombiniert "
            "Timoshenko-Biegung, Saint-Venant-Torsion und axiale Schwingungen.",
            "Die 384 Sprungbalken im Training stammen aus den früheren FEM-Referenzblöcken. "
            "Dazu kommen die 384 passenden gleichförmigen Balken. Die vier verschachtelten Reihen "
            "umfassen 24, 48, 96 und 192 Trainingspaare. Bis N = 96 sind die vier Auswahlen einer "
            "Größe disjunkt. Bei 192 kommt jedes Paar zweimal vor. Bei 384 bleibt eine Gesamtmenge. "
            "Eine Geometrie nutzt pro Fit jeweils N Balken und 6N Zielwerte.",
            "Der unabhängige Haupttest enthält 384 neue Paare mit je 128 Paaren pro Drittel von r. "
            "Innerhalb dieser Schichten wurden die Parameter unabhängig und gleichverteilt gezogen. "
            "Die Schichtzuordnung des gleichförmigen Balkens stammt von seinem gestuften Partner. "
            "Die gemeinsamen Parameter liegen im Haupttest in den Bereichen 0,60–1,20 m (L), "
            "60–100 mm (b), 80–140 mm (h₁), 70–210 GPa (E), 0,25–0,35 (ν) und 2.700–8.900 kg/m³ (ρ). "
            "Der Test mit engen Abständen enthält 48 zusätzliche Paare aus einem Pool von 10.000. "
            "Die Auswahl wechselt zwischen den beiden Geometrien und nimmt jeweils das noch freie "
            "Paar mit dem kleinsten relativen Abstand benachbarter 1D-Frequenzen. "
            "Im Extrapolationstest liegt je Paar genau einer der sechs gemeinsamen Parameter "
            "um 5–10 % der Intervallbreite außerhalb seines Bereichs, vier Paare pro Parameter und "
            "Richtung. Die beiden Zusatztests werden nur deskriptiv ausgewertet.",
            "### Was die 25 Modelle unterscheidet",
            table(["Variante","Eingaben","Lernziel je Rang"],
                  [["Direkt","L, b, h₁, E, ν, ρ und beim Sprung r, α","f(3D) in Hz"],
                   ["Skaliert","b/L, h₁/L, ν und beim Sprung r, α","ln(f(3D) · L / √(E/ρ))"],
                   ["1D-Korrektur","Wie skaliert","ln(f(3D) / f(1D))"],
                   ["Mit Moden","Zusätzlich Familie und Ordnung aller sechs 1D-Ränge als Indikatoren",
                    "ln(f(3D) / f(1D))"]],left=3),
            "Die vier Varianten verwenden jeweils MLP, RBF mit Ridge, POD + MLP, POD + GPR und GPR. "
            "MLP bezeichnet ein mehrschichtiges Perzeptron mit tanh und linearem Ausgang. "
            "Bis 256 Parametern kommt BFGS zum Einsatz, darüber L-BFGS. RBF verwendet radiale "
            "Basisfunktionen mit Maximin-Zentren oder allen unterschiedlichen Datenpunkten. "
            "GPR passt je aktivem Ziel einen Gaußprozess mit eigenen Längenskalen an. "
            "POD zerlegt die zentrierten Zielvektoren per Singulärwertzerlegung "
            "(Kandidatenränge 2, 4 und 6). Bei vollem Rang 6 ist die Basis eine Rotation. "
            "Skalierung, Entfernung konstanter Eingaben und POD beruhen auf den jeweiligen Trainingsdaten.",
            "Fünf Kontrollen ergänzen den Vergleich. Die ersten drei verwenden die reine 1D-Frequenz, "
            "die mittlere logarithmische Korrektur oder eine lineare Ridge-Korrektur. Das gemeinsame "
            "Netz mit zwölf versteckten Neuronen und die vier Experten mit 6, 6, 3 und 2 Neuronen "
            "verarbeiten je eine Modenzeile. Die 1D-Familie weist jede Zeile fest einem Experten zu. "
            "Für eine fehlende Expertenfamilie oder eine nicht abgebildete Ordnung bleibt die 1D-Frequenz "
            "unkorrigiert. Diese beiden Modelle ändern auch die Ausgabeform. Sie isolieren den Nutzen "
            "von Modenkennungen daher weniger gut als der Vergleich der beiden letzten Vektorvarianten.",
            "### Auswahl und Fehlerdefinition",
            "Für jede Trainingsmenge entscheidet eine vierfache, nach Sprungstärke geschichtete "
            "Kreuzvalidierung auf ganzen Balken. An erster Stelle steht MAPE, danach P95 und "
            "schließlich die Kandidatennummer. Die neuronale Vorauswahl nutzt Start 42. "
            "Die zwei besten Kandidaten erhalten die Starts 43 und 44 und werden über alle drei "
            "Starts bewertet. Die fünf Kontrollen haben feste Einstellungen. Nach Festlegung der "
            "Modelle dient der Test nur der Auswertung.",
            "Für jeden Frequenzrang ist der absolute relative Fehler 100 · |f̂ / f(3D) − 1|. "
            "MAPE ist das arithmetische Mittel dieser Prozentwerte. P95 ist der aufgerundete "
            "95-%-Rang der sortierten Fehler. Für neuronale Modelle werden zunächst pro Start "
            "die Kennzahlen berechnet und dann gemittelt. Die Maxima umfassen alle Starts. "
            "Der Vergleich misst Abweichungen zur FEM und enthält keine experimentellen Messwerte."]



def main(folder):
    summary, thresholds, picks, groups, contrasts, geom, mesh, bench, flags = analyse(folder)
    figures = folder/"figures"
    figures.mkdir(exist_ok=True)
    plot_curves(figures, summary)
    plot_contrasts(figures, contrasts)
    selections, winners = winners_section(picks, pd.read_csv(folder/"parameters.csv"))
    title = "# Eigenfrequenzen gleichförmiger Balken und Sprungbalken"
    lines = [title,
             "Welche Kombination aus Regressor, physikalischer Skalierung und Modeninformation "
             "sagt die ersten sechs Eigenfrequenzen mit möglichst wenigen 3D-FEM-Trainingsfällen voraus?",
             *conclusions(summary, contrasts, mesh, winners),
             *selections, *matrix_section(summary, thresholds), *contrast_section(contrasts, geom),
             *details_section(groups, winners), *gap_section(folder),
             *mesh_section(mesh), *benchmark_section(bench, winners),
             *methods_section(),
             "## Nachprüfung",
             "Die Auswertung prüft die Identität der geplanten Geometrien und Datenaufteilungen, "
             "die Schichtung der vier Validierungsfalten sowie die CV-Werte der gewählten Kandidaten. "
             "Aus den 4.406.400 vorhergesagten Frequenzen von 1.530 Modellläufen wurden alle acht "
             "Kennzahlen für 4.590 Kombinationen aus Lauf und Testmenge unabhängig von MATLAB "
             "neu berechnet und abgeglichen. Der Abgleich umfasst auch die Diagnostik nichtpositiver "
             "Frequenzen und vertauschter Ränge.",
             f"Von {flags[0]} protokollierten Validierungszeilen waren {flags[1]} fehlgeschlagen. "
             f"Unter den erfolgreichen Zeilen meldeten {flags[2]} den kleinsten Optimierungsstatus 0 "
             f"und {flags[3]} einen negativen Status. In den [1.530 abschließenden Fits](fit_status.csv) "
             f"gab es {flags[4]} Werte gleich 0 und {flags[5]} negative Werte. "
             "Zeilen ohne Optimierer bleiben dabei ungezählt. Nichtpositive Werte weisen trotz berechenbarer "
             "Fehlermaße auf eine mögliche unvollständige Optimierung hin.",
             *optimizer_section(folder, winners),
             "### Daten und Reproduktion",
             "[Trainingsdaten](training.csv) · [Testdaten](test.csv) · [Aufteilungen](folds.csv) · "
             "[Kandidaten](parameters.csv) · [Validierung](validation.csv) · [CV-Auswahl](selected.csv)",
             "[Vorhersagen](predictions.csv) · [MATLAB-Kennzahlen](summary_matlab.csv) · "
             "[Lernkurven](summary.csv) · [Schwellen](thresholds.csv) · [Geometrieeffekte](geometry_effects.csv)",
             "Der Bericht lässt sich aus dem Projektordner mit "
             f"`python workflows/frequency/report.py experiments/{folder.name}` erneut erzeugen. "
             "Dazu werden Python, NumPy, pandas, SciPy und Matplotlib benötigt."]
    (folder/"REPORT.md").write_text("\n\n".join(lines)+"\n", encoding="utf-8")
    print(f"Checked 1530 runs, 4590 metric sets, 30 contrasts. Wrote {folder/'REPORT.md'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("experiment", type=Path)
    main(parser.parse_args().experiment.resolve())

