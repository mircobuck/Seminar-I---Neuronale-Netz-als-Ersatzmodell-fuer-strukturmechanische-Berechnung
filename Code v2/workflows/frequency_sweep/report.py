"""Build the German summary of the paired frequency sweep after the test phase."""
from argparse import ArgumentParser
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.ticker import FuncFormatter, MaxNLocator
import numpy as np

from comparison import FULL, GEO, METHODS, NEW, analyze_sweep, fa, pilot_long, scaling


NAMES = {"gpr": "GPR", "pod_gpr": "POD-GPR", "mlp": "MLP", "pod_mlp": "POD-MLP",
         "rbf": "RBF", "deeponet": "DeepONet", "pinn": "PINN", "control": "PINN mit β = 0",
         "beam": "1D pur"}
TITLES = {"uniform": "Gleichförmiger Balken", "stepped": "Sprungbalken"}
INK, MUTED = "#173348", "#496576"
ACCENTS = {"deeponet": "#007468", "pinn": "#b64714"}


def fmt(value, digits=4):
    return f"{value:.{digits}f}".replace(".", ",")


def table(headers, rows):
    def line(cells):
        return "| " + " | ".join(map(str, cells)) + " |"
    return "\n".join([line(headers), line(["---"] + ["---:"]*(len(headers)-1)),
                      *map(line, rows)])


def figure(title, subtitle, **layout):
    fig, axes = plt.subplots(1, 2, figsize=(12, 5))
    fig.subplots_adjust(left=.117, top=.72, bottom=.10, **layout)
    fig.text(.024, .902, title, size=19, weight="bold", color=INK)
    fig.text(.025, .842, subtitle, color=MUTED, size=11)
    for ax, g in zip(axes, GEO):
        ax.set_title(TITLES[g], loc="left", size=13, pad=10, color=INK, weight="bold")
        ax.spines[:].set_visible(False)
        ax.tick_params(length=0, pad=6, colors=MUTED)
    return fig, axes


def charts(out, board, main):
    fig, axes = figure("Fehler der ersten sechs Eigenfrequenzen",
                       "Mittlerer absoluter relativer Fehler in % mit 95-%-Bootstrap-Intervall"
                       "   ·   Je 384 Trainings- und Testbalken   ·   Getrennte Skalen",
                       right=.922, wspace=.66)
    for ax, g in zip(axes, GEO):
        data = board.sort_values(g + "Rank").reset_index(drop=True)
        names = [NAMES[m] for m in data.method]
        ax.set_yticks(range(len(data)), names, fontsize=11)
        for i, method in enumerate(data.method):
            low, val, high = (data.loc[i, g + k] for k in ("Lo95Pct", "MapePct", "Hi95Pct"))
            color = ACCENTS.get(method, INK)
            ax.hlines(i, low, high, color=color, lw=2.2)
            ax.scatter(val, i, color=color, s=66, ec="white", lw=1, zorder=3)
            ax.text(1.025, i, fmt(val), color=color, va="center", transform=ax.get_yaxis_transform())
            ax.get_yticklabels()[i].set_color(color)
        ax.set_ylim(len(data)-.5, -.5)
        ax.set_xlim(left=0)
        ax.set_axisbelow(True)
        ax.grid(axis="x", color="#dce4e8")
        ax.xaxis.set_major_locator(MaxNLocator(5))
        ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:.3g}".replace(".", ",")))
    fig.savefig(out / "ranking.png", dpi=165)
    plt.close(fig)

    fig, axes = figure("Wie viel bringen zusätzliche Trainingsbalken?",
                       "Frequenz-MAPE in % je Trainingsgröße   ·   Die dunkelste Zelle markiert"
                       " jeweils den kleinsten Fehler einer Spalte.",
                       right=.98, wspace=.39)
    palette = LinearSegmentedColormap.from_list("score", ["#075f57", "#b9e6d9", "#eff4f6"])
    for ax, g in zip(axes, GEO):
        y = main[main.geometry == g].pivot(index="method", columns="nTrain", values="mapePct")
        y = y.loc[board.method, fa.SIZES]
        colors = y.rank(method="min").to_numpy()
        ax.imshow(colors, aspect="auto", interpolation="nearest", cmap=palette, vmin=1, vmax=len(METHODS))
        ax.set_xticks(range(len(fa.SIZES)), [f"N = {s}" for s in fa.SIZES])
        ax.set_yticks(range(len(y)), [NAMES[m] for m in y.index], fontsize=11)
        for (i, j), val in np.ndenumerate(y.to_numpy()):
            ax.text(j, i, fmt(val), va="center", ha="center",
                    color="white" if colors[i, j] <= 2 else INK,
                    weight="bold" if colors[i, j] == 1 else "normal")
    fig.savefig(out / "learning.png", dpi=165)
    plt.close(fig)


def top3(board, column):
    return " · ".join(NAMES[m] for m in board.nsmallest(3, column).method)


def introduction(board):
    return [
        "# Sieben Ersatzmodelle für die ersten sechs Eigenfrequenzen",
        f"**Top 3 bei gleicher Gewichtung der beiden Geometrien**  \n{top3(board, 'overallRank')}",
        f"**Sprungbalken**  \n{top3(board, 'steppedRank')}",
        f"**Gleichförmiger Balken**  \n{top3(board, 'uniformRank')}",
        "[Architekturen und Optimierung](VERFAHREN.md) · [Vorversuch](../frequency_neural_v1/REPORT.md)"
        " · [Ausgangsstudie](../frequency_v1/REPORT.md)",
        "Die Rangfolge beruht auf der mittleren absoluten relativen Abweichung der sechs Frequenzen "
        "von der 3D-FEM bei jeweils 384 Trainingsbalken. Die Modellwahl erfolgte auf Trainingsfolds. "
        "Die 384 Haupttestpaare waren aus der früheren Studie bekannt. Die Ergebnisse sind explorativ.",
        "![Frequenzfehler je Geometrie im Haupttest](ranking.png)",
        "## Wie stabil ist die gemeinsame Auswahl?",
        "Je Geometrie entscheidet die kleinere Frequenz-MAPE, bei Gleichstand das kleinere P95. "
        "Für die gemeinsame Liste zählt der Mittelwert beider Plätze. Bei gleichem Mittelrang hat "
        "das Modell mit dem kleineren Fehler am Sprungbalken Vorrang. Die letzte Spalte zeigt, "
        "wie häufig das Verfahren bei Wiederholungen mit neu gezogenen Testpaaren unter die ersten "
        "drei kommt. Sie misst die Empfindlichkeit gegenüber der Zusammensetzung des Tests.",
        table(["Platz und Verfahren", "Gleichförmig", "Mit Sprung", "Mittelrang", "Top 3 im Bootstrap"],
              [[f"{r.overallRank}. {NAMES[r.method]}", r.uniformRank, r.steppedRank, fmt(r.meanRank, 1),
                fmt(r.bootstrapTop3Pct, 1)+" %"] for r in board.itertuples()]),
        f"**Nach Kreuzvalidierung** ergibt dieselbe Rangregel für die ausgewählten Modelle "
        f"{top3(board, 'cvOverallRank')}. Diese Folds dienten zugleich der Auswahl der Hyperparameter.",
        f"**Wenn die Fehlerhöhe zählt**, ergibt sich {top3(board, 'ratioRank')}. "
        "Hier wird die MAPE je Geometrie durch die MAPE der reinen 1D-Rechnung geteilt. "
        "Der kleinere Mittelwert der beiden Quotienten gewinnt. Diese Regel berücksichtigt "
        "auch die Größe der Abstände zwischen den Modellen.",
    ]


def geometry_section(g, board, scores, ranks, pairs):
    methods = board.sort_values(g+"Rank").method.tolist()
    full = scores[(scores.nTrain == FULL) & (scores.geometry == g)].set_index(["method", "split"])
    rows = []
    for m in [*methods, "control", "beam"]:
        a = full.loc[m, "main"]
        rows.append([NAMES[m], fmt(a.mapePct), fmt(a.lambdaMapePct), fmt(a.p95Pct), fmt(a.maxPct, 3),
                     fmt(a.maeHz, 3), fmt(a.allSixWithin1Pct, 1), fmt(a.unsortedBeams, 1),
                     fmt(full.loc[(m, "gap"), "mapePct"]), fmt(full.loc[(m, "extra"), "mapePct"])])
    a, b = methods[2:4]
    d = pairs[(pairs.geometry == g) & pairs.methodA.isin([a, b]) & pairs.methodB.isin([a, b])].iloc[0]
    low, high = (d.lo95PP, d.hi95PP) if d.methodA == a else (-d.hi95PP, -d.lo95PP)
    details = (ranks[(ranks.geometry == g) & (ranks.split == "main") & ranks.method.isin(NEW)]
               .sort_values("mapePct", ascending=False).drop_duplicates("method"))
    worst = " und ".join(f"für {NAMES[r.method]} bei Rang {r.rank} ({fmt(r.mapePct)} %)"
                         for r in details.itertuples())
    return [
        "### " + TITLES[g],
        table(["Modell", "MAPE f", "MAPE λ", "P95", "Max.", "MAE Hz", "Alle sechs",
               "Invers", "Eng", "Extra"], rows),
        f"Platz 3 ({NAMES[a]}) liegt um {fmt(abs(d.deltaPP), 5)} Prozentpunkte vor Platz 4 "
        f"({NAMES[b]}). Das gepaarte 95-%-Intervall der Differenz liegt zwischen "
        f"{fmt(low, 5)} und {fmt(high, 5)} Prozentpunkten."
        + (" Es schließt null ein." if low <= 0 <= high else ""),
        f"Der größte mittlere Frequenzfehler liegt {worst}.",
    ]


def neural_section(pairs, scores):
    rows = []
    long = pilot_long()
    changes = []
    for g in GEO:
        effects = []
        for a, b in [("deeponet_v1", "deeponet"), ("pinn_v1", "pinn"), ("control", "pinn")]:
            t = pairs[(pairs.geometry == g) & (pairs.methodA == a) & (pairs.methodB == b)].iloc[0]
            row = scores[(scores.geometry == g) & (scores.nTrain == FULL) &
                         (scores.split == "main") & (scores.method == b)].iloc[0]
            base = "β = 0" if a == "control" else "Vorversuch"
            if a != "control":
                previous = long.loc[g, b]
                change = 100 * (t.mapeBPct / previous - 1)
                effects.append(f"{NAMES[b]} von {fmt(previous)} auf {fmt(t.mapeBPct)} % "
                               f"({fmt(change, 1)} % relativ)")
            rows.append([TITLES[g], f"{NAMES[b]} − {base}", fmt(t.mapeAPct), fmt(t.mapeBPct),
                         f"{fmt(row.minMapePct)}–{fmt(row.maxMapePct)}", fmt(t.deltaPP, 5),
                         f"[{fmt(t.lo95PP, 5)}, {fmt(t.hi95PP, 5)}]", t.nPairsBetterB])
        changes.append(f"- **{TITLES[g]}** · " + ", ".join(effects))
    return [
        "## Was bringen die neuen Einstellungen und der Physikterm?",
        "Der Vorversuch verwendete eine versteckte Schicht und maximal 600 L-BFGS-Schritte. "
        "Der Vergleich umfasst alle Änderungen am Training einschließlich des Rechenbudgets. "
        "Die Kontrolle β = 0 schaltet den Physikterm bei sonst gleicher PINN-Konfiguration ab. "
        "Die ersten beiden Messwerte sind Frequenz-MAPE in %. Negative Differenzen sprechen für "
        "das neue Modell. Die letzte Spalte zählt die Testbalken mit kleinerem Fehler nach Mittelung "
        "über die sechs Ränge und drei Starts.",
        table(["Balken", "Vergleich", "Referenz", "Neu", "Starts min–max", "Δ in Pp.",
               "95-%-Intervall in Pp.", "Besser von 384"], rows),
        "**Vergleich mit längerem Training.** Die [Fortsetzung des Vorversuchs]"
        "(../frequency_neural_v1/long_budget.csv) nutzte nach 600 Schritten einen L-BFGS-Neustart "
        "und insgesamt bis zu 2.500 Iterationen. Gegenüber diesen weitertrainierten Modellen "
        "ändert sich die Frequenz-MAPE wie folgt. Gleiche Schrittzahlen können je nach "
        "Optimierer und Architektur unterschiedlich viel Rechenzeit erfordern.",
        "\n".join(changes),
    ]


def scaling_section(drift):
    rows = []
    for g in GEO:
        for m in ["pinn", "control", "deeponet"]:
            cells = ["< 0,00001" if x < .00001 else fmt(x, 5) for x in drift.loc[g, m]]
            rows.append([TITLES[g], NAMES[m], *cells])
    return [
        "### Hält das Netz die physikalischen Skalierungsgesetze ein?",
        "Das parametrische PINN bestraft eine Abhängigkeit der gelernten Korrektur von Länge, "
        "E-Modul und Dichte bei geometrischer Ähnlichkeit. DeepONet bekommt bereits "
        "dimensionslose Profile. Bei der Prüfung bleibt das Profil konstant. Um 10 % größere "
        "Abmessungen teilen alle Frequenzen durch 1,1. Ein um 21 % größerer E-Modul multipliziert "
        "sie mit 1,1 und eine um 21 % höhere Dichte teilt sie durch 1,1. Bei gleichzeitiger "
        "Änderung von Abmessungen und E-Modul bleibt die Frequenz gleich.",
        "Die Tabelle zeigt die [mittlere absolute relative Abweichung](scaling.csv) in % von "
        "der jeweils skalierten eigenen Modellvorhersage für die Haupttestbalken. Die 1D-Frequenzen "
        "werden dabei analytisch skaliert. Kleine Werte zeigen, dass die gelernte Korrektur "
        "konstant bleibt. Die Genauigkeit gegenüber der 3D-FEM wird separat gemessen.",
        table(["Balken", "Modell", "Längen", "E-Modul", "Dichte", "Längen und E-Modul"], rows),
    ]


def report(out):
    drift = scaling(out)
    scores, ranks, contrasts, board = analyze_sweep(out)
    pairs = contrasts[contrasts.nTrain == FULL]
    use = scores[((scores.variant == "modes") & scores.method.isin(METHODS + ["control"])) |
                 (scores.method == "beam")]
    charts(out, board, use[(use.split == "main") & use.method.isin(METHODS)])
    parts = introduction(board)
    if (out / "confirmation_predictions.csv").is_file():
        parts.insert(1, "**[Bestätigung auf neuen, separat ausgewerteten Balkenpaaren]"
                        "(BESTAETIGUNG.md)** · Die folgenden Zahlen beziehen sich auf den bisherigen Haupttest.")
    parts += [
        "## Genauigkeit bei 384 Trainingsbalken",
        "Relative Fehler in %. P95 und Maximum beziehen sich auf Frequenzen. „Alle sechs“ zählt "
        "Balken mit höchstens 1 % Fehler auf jedem Rang, „Invers“ Balken mit mindestens einer "
        "Rangumkehr. Die beiden Zusatztests mit je 48 Paaren untersuchen enge Frequenzabstände "
        "und Extrapolation. Ihre Frequenz-MAPE geht separat in „Eng“ und „Extra“ ein. Die beiden "
        "Kontrollen am Tabellenende bleiben außerhalb der Rangliste.",
    ]
    for g in reversed(GEO):
        parts += geometry_section(g, board, use, ranks, pairs)
    parts += neural_section(pairs, use)
    parts += scaling_section(drift)
    parts += [
        "## Datenbedarf",
        "![Fehler nach Trainingsgröße](learning.png)",
        "Jede Spalte verwendet dieselben 384 Haupttestpaare. Für N = 24 bis 192 zählen jeweils "
        "vier Auswahlen, für N = 384 eine. Die kleineren Trainingsgrößen haben einen eigenen "
        "Suchraum. Ein Sprung zu N = 384 erfasst daher auch Änderungen der Modellauswahl.",
        "## Vergleichsgrundlage und Grenzen",
        "- Die fünf historischen Verfahren verwenden die archivierten Prognosen aus der Variante "
        "mit Modeninformation. Diese lieferte bei N = 384 in allen zehn Fällen die kleinste "
        "Validierungs-MAPE der vier Eingabevarianten. Alle sieben Verfahren nutzen die "
        "1D-Rechnung. Suchräume und Rechenbudgets sind unterschiedlich.\n"
        "- Die Ränge bleiben unverändert. Für λ = (2πf)² wird der relative Fehler einzeln vor "
        "der Mittelung berechnet. P95 bezeichnet den sortierten Wert an Position ⌈0,95 n⌉. "
        "Die Kennzahlen werden je Lauf berechnet und dann gemittelt, das Maximum gilt über "
        "alle Läufe. Neuronale Modelle nutzen die Starts 42, 43 und 44. GPR, POD-GPR und RBF "
        "sind deterministisch.\n"
        "- Der Bootstrap zieht 10.000-mal je 128 ganze Paare mit Zurücklegen aus jedem Drittel "
        "des Höhenverhältnisses (Start 20261213). Die punktweisen Intervalle gelten bei festen "
        "Modellen und berücksichtigen weder die Auswahl der aufgeführten Vergleiche noch neue "
        "Trainingsdaten.\n"
        "- Die 3D-FEM auf dem Basisnetz ist die Referenz. Die frühere Netzverfeinerung änderte "
        "eine Rangfrequenz um bis zu 0,4977 %. Eine gleich große Genauigkeit am realen Bauteil "
        "lässt sich aus dieser Studie allein nicht ableiten.",
        "[Rangliste](ranking.csv) · [Kennzahlen](summary.csv) · [Einzelränge](by_rank.csv) · "
        "[Untergruppen](subgroups.csv) · [Gepaarte Differenzen B − A](paired.csv) · "
        "[Trainingsauswahl](choices.csv) · [Einzelprognosen](predictions.csv)",
    ]
    (out / "REPORT.md").write_text("\n\n".join(parts)+"\n", encoding="utf-8")
    print("Paired comparison written to", out / "REPORT.md")
    print(board[["method", "overallRank", "uniformMapePct", "steppedMapePct"]].to_string(index=False))


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    report(parser.parse_args().out)
