"""Generate the comparison figures and German report from the checked run tables."""
import argparse
import hashlib
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FixedLocator, FuncFormatter, NullFormatter
import numpy as np
import pandas as pd

from analyze import BASE, DEFAULT_OUT, NEW, ROOT, fa

NAMES = {"stepped": "Sprungbalken", "uniform": "Gleichförmiger Balken"}
LABEL = {"beam": "1D pur", "gpr": "GPR", "mlp": "MLP", "deeponet": "DeepONet",
         "pinn": "PINN", "control": "Kontrolle"}
COLORS = {"gpr": "#1c364b", "mlp": "#5369b1", "deeponet": "#008579",
          "pinn": "#cb511c", "control": "#85848b"}
MARKERS = dict(zip(COLORS, ["s", "v", "o", "D", "x"]))
METHODS = list(COLORS)


def number(x, digits=4):
    return f"{x:.{digits}f}".replace(".", ",")


def table(header, rows):
    def line(row):
        return "| " + " | ".join(map(str, row)) + " |"
    return "\n".join([line(header), line(["---"] + ["---:"]*(len(header)-1)),
                      *[line(row) for row in rows]])


def charts(out, scores, ranks):
    plt.rcParams.update({"font.size": 11, "text.color": "#173348",
                         "axes.labelcolor": "#173348", "xtick.color": "#3e5869",
                         "ytick.color": "#3e5869", "font.family": "DejaVu Sans"})
    for learning in (True, False):
        fig, axes = plt.subplots(1, 2, figsize=(12, 5.7))
        fig.subplots_adjust(left=.08, right=.97, top=.73, bottom=.22, wspace=.23)
        title = ("Wie viele Trainingsbalken braucht das Modell?" if learning else
                 "Bei welchen Eigenwerten entstehen die größten Fehler?")
        subtitle = ("Mittlerer absoluter relativer Frequenzfehler in %   ·   logarithmische Skala" if learning else
                    "Mittlerer absoluter relativer Eigenwertfehler in %   ·   384 Trainingsbalken")
        fig.text(.055, .915, title, size=19, weight="bold")
        fig.text(.055, .85, subtitle + "   ·   Haupttest", color="#435b6c")
        for ax, g in zip(axes, ["uniform", "stepped"]):
            ax.set_title(NAMES[g], loc="left", fontsize=13, weight="bold", pad=10)
            ax.spines[:].set_visible(False)
            ax.grid(axis="y", color="#dce4e8", linewidth=.9)
            ax.set_axisbelow(True)
            ax.tick_params(length=0, pad=7)
            ax.margins(x=.065, y=.12)
            for i, method in enumerate(METHODS):
                frame = scores if learning else ranks
                data = frame[(frame.geometry == g) & (frame.method == method) &
                             (frame.variant == "modes") & (frame.split == "main")]
                if learning:
                    t = data.sort_values("nTrain")
                    ax.plot(np.arange(5), t.mapePct, marker=MARKERS[method], ms=6, lw=2,
                            ls="--" if method == "control" else "-",
                            color=COLORS[method], label=LABEL[method])
                else:
                    t = data.sort_values("rank")
                    ax.bar(t["rank"]+(i-2)*.155, t.lambdaMapePct,
                           width=.145, color=COLORS[method], label=LABEL[method])
            if learning:
                ax.set_yscale("log")
                ax.set_xticks(np.arange(5), fa.SIZES)
                ax.set_xlabel("Trainingsbalken", labelpad=9)
                lo, hi = ax.get_ylim()
                ticks = [a*10.0**b for b in range(-5, 2) for a in (1, 2, 3, 5, 7)
                         if lo <= a*10.0**b <= hi]
                ax.yaxis.set_major_locator(FixedLocator(ticks))
                ax.yaxis.set_minor_formatter(NullFormatter())
                ax.tick_params(which="minor", length=0)
            else:
                ax.set_xticks(range(1, 7))
                ax.set_xlabel("Frequenzrang", labelpad=9)
            ax.yaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:.3g}".replace(".", ",")))
        fig.legend(*axes[0].get_legend_handles_labels(), loc="lower center",
                   bbox_to_anchor=(.5, .012), ncol=5, frameon=False, handlelength=2)
        fig.savefig(out/("learning.png" if learning else "ranks.png"), dpi=160)
        plt.close(fig)


def check_validation(out):
    cv = pd.read_csv(out/"validation.csv")
    fits = pd.read_csv(out/"fit_status.csv")
    choices = pd.read_csv(out/"choices.csv")
    key = fa.KEY
    fa.require(len(cv) == 2040 and len(fits) == 306 and len(choices) == 102,
               "Unexpected number of fits")
    fa.require((cv.flag >= 0).all() and (fits.flag >= 0).all(), "Failed fit")
    fa.require(set(cv.fold) == {1, 2, 3, 4} and set(cv.seed) == {42, 43, 44} and
               not cv.duplicated(key+["candidate", "fold", "seed"]).any(), "CV grid")
    groups = cv.groupby(key+["candidate"])
    fa.require(groups.size().eq(12).all(), "Partial validation")
    best = (groups[["mapePct", "p95Pct"]].mean().reset_index()
            .sort_values(["mapePct", "p95Pct", "candidate"]).drop_duplicates(key))
    pick = choices.merge(best, on=key, validate="1:1", suffixes=("", "_best"))
    fa.require(len(pick) == 102 and (pick.candidate == pick.candidate_best).all() and
               np.allclose(pick.cvMapePct, pick.mapePct) and np.allclose(pick.cvP95Pct, pick.p95Pct),
               "Training choices disagree with validation")
    widths = choices.pivot(index=["geometry", "selection", "nTrain"], columns="method", values="width")
    fa.require(widths.pinn.equals(widths.control), "Unmatched control")
    fa.require((choices.beta == np.where(choices.method == "pinn", 10, 0)).all(), "Incorrect beta")
    tests = pd.read_csv(out/"summary_matlab.csv")
    fa.same_index(fits, fa.RUN, pd.MultiIndex.from_frame(tests[tests.split == "main"][fa.RUN]),
                  "fit_status.csv")
    fa.require(len(fits.merge(choices, on=key+["candidate"], validate="m:1")) == 306, "Choice mismatch")
    return cv, fits, choices


def check_fresh(out):
    new = pd.read_csv(out/"fresh.csv")
    fresh = pd.read_csv(out/"fresh_predictions.csv")
    frame = fresh.merge(new, on=["geometry", "pair"], validate="m:1")
    fa.require(len(frame) == 338 and len(new) == 26 and
               not frame.duplicated(["geometry", "method", "seed", "pair"]).any(), "New FEM cases")
    ratio = frame[fa.columns("predHz")].to_numpy()/frame[fa.columns("solidHz")].to_numpy()
    np.testing.assert_allclose(frame.mapePct, np.mean(100*abs(ratio-1), axis=1), atol=1e-10)
    np.testing.assert_allclose(frame.lambdaMapePct, np.mean(100*abs(ratio**2-1), axis=1), atol=1e-10)
    return frame


def audit(out):
    here = Path(__file__).resolve().parent
    files = [here/"analyze.py", here/"report.py", ROOT/"runFrequencyNeuralStudy.m",
             ROOT/"compareBeamSpectrum.m", ROOT/"tests"/"FrequencyNeuralStudyTest.m",
             ROOT/"workflows"/"frequency"/"frequency_analysis.py", here/"README.md",
             *sorted((here/"+freqnet").glob("*.m")),
             *[BASE/name for name in ("test.csv", "predictions.csv", "summary_matlab.csv",
                                      "training.csv", "folds.csv", "summary.csv", "freeze.csv")],
             *sorted(p for p in out.glob("*.csv") if p.name != "audit.csv"),
             *out.glob("EINORDNUNG.md"), out/"long_budget.mat", out/"long_budget.sha256",
             out/"learning.png", out/"ranks.png", out/"REPORT.md"]
    pd.DataFrame([(str(path.relative_to(ROOT).as_posix()) if ROOT in path.parents else path.name,
                   hashlib.sha256(path.read_bytes()).hexdigest()) for path in files],
                 columns=["file", "sha256"]).to_csv(out/"audit.csv", index=False)


def report(out):
    cv, fits, choices = check_validation(out)
    scores = pd.read_csv(out/"summary.csv")
    ranks = pd.read_csv(out/"by_rank.csv")
    paired = pd.read_csv(out/"paired.csv")
    fresh = check_fresh(out)
    timing = pd.read_csv(out/"benchmark.csv")
    similarity = pd.read_csv(out/"similarity.csv")
    budget = pd.read_csv(out/"long_budget.csv")
    charts(out, scores, ranks)
    use = scores[((scores.variant == "modes") & scores.method.isin(METHODS)) |
                 (scores.method == "beam")]
    full = use[use.nTrain == 384].set_index(["geometry", "method", "split"])
    text = ["# DeepONet und parametrisches PINN für die ersten sechs Eigenwerte",
            "Explorativer Nachtrag zur [Frequenzstudie](../frequency_v1/REPORT.md) vom 13.12.2026 · "
            "[Versuchsplan, Physik und MATLAB-Aufruf](../../workflows/frequency_neural/README.md)",
            "## Entscheidung bei 384 Trainingsbalken"]
    for g, label in NAMES.items():
        order = sorted(METHODS, key=lambda m: full.loc[(g, m, "main")].mapePct)
        best = next(m for m in order if m in ("deeponet", "pinn"))
        text.append(f"**{label}.** Unter den fünf hier verglichenen Lernverfahren liegt "
                    f"{LABEL[order[0]]} bei der Frequenz-MAPE vorn "
                    f"({number(full.loc[(g, order[0], 'main')].mapePct)} %). "
                    f"Von den beiden neuen Ansätzen erreicht {LABEL[best]} den kleineren Fehler "
                    f"({number(full.loc[(g, best, 'main')].mapePct)} %).")
    text += ["Die Hauptkennzahl ist wie bisher der mittlere absolute relative Fehler der Frequenzen f in Hz. "
             "Für die Eigenwerte λ = (2πf)² wird der relative Fehler einzeln vor der Mittelung berechnet. "
             "Alle Angaben beziehen sich auf das 3D-Basisnetz. Bei der früheren Netzprüfung änderte sich "
             "eine Rangfrequenz durch Verfeinerung um bis zu 0,4977 %. Das begrenzt die Aussage über reale Balken.",
             "![Lernkurven auf dem Haupttest](learning.png)",
             "Alle Kurven verwenden dieselben 384 Haupttestpaare wie im Dezemberlauf. "
             "Die Stufen 24 bis 192 mitteln über vier Trainingsauswahlen, 384 über eine. "
             "Bei neuronalen Netzen gehen pro Auswahl drei Starts gleichgewichtet ein. "
             "GPR und MLP nutzen die jeweils früher gewählte Variante mit Modeninformation. "
             "Die Kontrolle ist das PINN mit identischen Eingaben und abgeschaltetem Physikterm."]
    for g, label in NAMES.items():
        text += ["## "+label,
                 "Fehler in Prozent, MAE in Hz. P95 und Maximum beziehen sich auf Frequenzen. "
                 "„Alle sechs“ zählt Balken mit höchstens 1 % Fehler auf jedem Rang, "
                 "„Invers“ zählt Balken mit mindestens einer Rangumkehr, jeweils je Lauf von 384. "
                 "Die beiden letzten Spalten zeigen die Frequenz-MAPE für je 48 weitere Balken."]
        rows = []
        for m in ["beam", *METHODS]:
            a = full.loc[(g, m, "main")]
            rows.append([LABEL[m], number(a.mapePct), number(a.lambdaMapePct),
                         number(a.p95Pct), number(a.maxPct, 3), number(a.maeHz, 3),
                         number(a.allSixWithin1Pct, 1), number(a.unsortedBeams, 1),
                         number(full.loc[(g, m, "gap")].mapePct), number(full.loc[(g, m, "extra")].mapePct)])
        text += [table(["Modell", "MAPE f", "MAPE λ", "P95", "Max.", "MAE", "Alle sechs",
                        "Invers", "Eng", "Extra"], rows),
                 "Frequenz-MAPE je Trainingsgröße in Prozent",
                 table(["N", *[LABEL[m] for m in METHODS]],
                       [[n, *[number(use[(use.nTrain == n) & (use.method == m) &
                                         (use.geometry == g) & (use.split == "main")].mapePct.item())
                              for m in METHODS]] for n in fa.SIZES])]
    text += ["![Eigenwertfehler nach Rang](ranks.png)", "## Unterschiede auf denselben Balken",
             "Eine negative Differenz bedeutet einen kleineren Fehler für das zuerst genannte Modell. "
             "Das 95-%-Intervall beruht auf 10.000 geschichteten Wiederholungen mit ganzen Testbalken. "
             "Es ist punktweise und setzt die trainierten Modelle als gegeben voraus. "
             "Die letzte Spalte zählt die Balken mit kleinerem mittlerem Frequenzfehler für das erste Modell."]
    rows = []
    for g, label in NAMES.items():
        for row in paired[(paired.geometry == g) & (paired.nTrain == 384) &
                          (paired.methodB != "control")].itertuples():
            rows.append([label, LABEL[row.methodB]+" − "+LABEL[row.methodA],
                         number(row.deltaPP, 5), f"[{number(row.lo95PP, 5)}, {number(row.hi95PP, 5)}]",
                         number(row.lambdaDeltaPP, 5),
                         f"[{number(row.lambdaLo95PP, 5)}, {number(row.lambdaHi95PP, 5)}]",
                         str(row.nPairsBetterB)+" / 384"])
    text += [table(["Balken", "Differenz", "Δ f in Pp.", "95-%-Intervall f", "Δ λ in Pp.",
                    "95-%-Intervall λ", "Besser (f)"], rows),
             "## Neue 3D-Fälle und physikalische Ähnlichkeit",
             "Die 12 neuen Paare mit vier pro Höhenverhältnis-Drittel wurden getrennt von der ursprünglichen "
             "Testmatrix berechnet. Sie sind eine kleine Plausibilitätsprobe. Für die Ähnlichkeitsprüfung "
             "wurden die 384 Hauptfälle je Modell viermal verändert. Bei proportionaler Vergrößerung aller "
             "Längen um 10 % folgt f′ = f/1,1. Eine Erhöhung von E oder ρ um 21 % ergibt 1,1 f bzw. f/1,1. "
             "Bei gleichzeitiger Erhöhung von Längen und E bleibt f gleich. Die letzten Spalten zeigen "
             "mittlere absolute Abweichungen von diesen Gesetzen in Prozent, jeweils relativ zur skalierten "
             "eigenen Vorhersage. Die Änderung kann aus dem Trainingsbereich führen."]
    rows = []
    for g, label in NAMES.items():
        for m in METHODS:
            z = fresh[(fresh.geometry == g) & (fresh.method == m) & (fresh.pair > 0)]
            sim = similarity[(similarity.geometry == g) & (similarity.method == m)]
            rows.append([label, LABEL[m], number(z.mapePct.mean()), number(z.lambdaMapePct.mean()),
                         *[number(sim[sim.change == c].meanDriftPct.mean(), 5)
                           for c in ["length", "young", "density", "combined"]]])
    text += [table(["Balken", "Modell", "12 neu f", "12 neu λ", "Längen", "E", "ρ", "Längen + E"], rows),
             "### Rechenbeispiel mit einem zusätzlichen Sprungbalken",
             "Länge 900 mm, Breite 80 mm, Höhe von 100 auf 60 mm ab 360 mm, E = 140 GPa, "
             "ν = 0,30, ρ = 6.000 kg/m³. MATLAB liefert mit `[fHz,lambda] = compareBeamSpectrum()` "
             "beide Zielgrößen. Frequenzen in Hz für jeweils ein gespeichertes Modell "
             "(Netzstart 42, GPR deterministisch). Dieser Fall ist in keiner Fehlerstatistik enthalten."]
    case = fresh[(fresh.pair == 0) & (fresh.geometry == "stepped") & fresh.seed.isin([42, 0])].set_index("method")
    text += [table(["Rang", "3D-FEM", "GPR", "MLP", "DeepONet", "PINN"],
                   [[i, number(case.loc["gpr", "solidHz"+str(i)], 2),
                     *[number(case.loc[m, "predHz"+str(i)], 2) for m in METHODS[:-1]]]
                    for i in range(1, 7)]),
             "## Rechenaufwand und Optimierungsbudget",
             f"Das Optimierungslimit wurde bei {(cv.flag == 0).sum()} von {len(cv)} Validierungsfits "
             f"und {(fits.flag == 0).sum()} von {len(fits)} finalen Fits erreicht. "
             "Diese Lösungen sind enthalten. Für die Sensitivitätsprüfung wurden bei N = 384 die Gewichte "
             "ohne neue Auswahl mit frischer L-BFGS-Historie bis zu insgesamt 2.500 Iterationen weitertrainiert. "
             f"Davon erreichten {(budget[budget.split == 'main'].flag == 0).sum()} von 18 Fits erneut das Limit. "
             "Die Ergebnisse sind budgetabhängig und belegen keine vollständige Konvergenz."]
    rows = []
    for g, label in NAMES.items():
        for m in NEW:
            c = choices[(choices.geometry == g) & (choices.method == m) & (choices.nTrain == 384)].iloc[0]
            b = budget[(budget.geometry == g) & (budget.method == m) & (budget.split == "main")]
            a = full.loc[(g, m, "main")]
            rows.append([label, LABEL[m], int(c.width), number(c.cvMapePct), number(a.mapePct),
                         f"{number(a.minMapePct)} – {number(a.maxMapePct)}", number(b.mapePct.mean()),
                         number(c.searchSeconds, 1), number(c.fitSeconds, 2)])
    text += [table(["Balken", "Modell", "Breite", "CV %", "MAPE 600¹", "Starts min – max", "MAPE 2.500¹", "CV s", "Fit s"], rows),
             "¹ Die Spalten 600 und 2.500 zeigen die Frequenz-MAPE in Prozent bei der jeweiligen "
             "Iterationsgrenze. Zeiten pro Auswahl und im Mittel je finalem Start während des Trainings. "
             "Für die Kontrolle wurde nur die passende Breite geprüft. Die frühere Serie untersuchte "
             "mehr Kandidaten und nutzte ein anderes Optimierungsbudget.",
             "Die Einzelzeit umfasst die 1D-Berechnung und die Netzauswertung ab SI-Parametern. "
             "Je Verfahren wurde das erste Modell auf einem Rechenthread nach Warmlauf an zwölf "
             "Balken je 30-mal gemessen. Angegeben ist der Median der zwölf Mediane in Millisekunden. "
             "Die Stapelzeit ist der Median von drei Durchläufen mit 384 Balken."]
    rows = []
    for g, label in NAMES.items():
        for m in METHODS:
            t = timing[(timing.geometry == g) & (timing.method == m)].iloc[0]
            rows.append([label, LABEL[m], number(1000*t.predictSeconds, 3), number(t.batchSeconds, 3)])
    text += [table(["Balken", "Modell", "Einzelfall ms", "384 Balken s"], rows),
             "## Nachweise",
             "Die 25 archivierten und drei neuen Verfahren stehen in der [Gesamtmatrix](summary.csv). "
             "Die Auswertung prüft für sämtliche Einzelmodelle Fall-IDs und alle acht MATLAB-Kennzahlen "
             "aus den rohen Hz-Werten. Eigenwertfehler und Rangdiagnosen werden daraus neu berechnet.",
             "[Validierung](validation.csv) · [Auswahl](choices.csv) · [Fitstatus](fit_status.csv) · "
             "[Modellprüfsummen](freeze.csv) · [Einzelprognosen](predictions.csv) · [Ränge](by_rank.csv) · "
             "[Vergleiche](paired.csv) · [Langes Budget](long_budget.csv) · [Neue FEM-Fälle](fresh.csv) · "
             "[Neue Vorhersagen](fresh_predictions.csv) · [Skalierung](similarity.csv) · [Prüfsummen](audit.csv)"]
    if (out/"EINORDNUNG.md").is_file():
        text.insert(2, "[Empfehlung und Grenzen dieses Laufs](EINORDNUNG.md)")
    (out/"REPORT.md").write_text("\n\n".join(text)+"\n", encoding="utf-8")
    audit(out)
    print("Report checked and written:", out/"REPORT.md")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    report(parser.parse_args().out)
