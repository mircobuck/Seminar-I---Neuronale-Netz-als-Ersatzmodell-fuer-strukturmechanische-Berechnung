"""Check the staged, training-only search and describe its paired grid contrasts."""
from argparse import ArgumentParser
from itertools import product
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

KEY = ["geometry", "method", "nTrain", "selection"]
ID = KEY + ["candidate"]
CFG = ["depth", "width", "activation", "optimizer", "rate", "beta", "ridge", "latent", "query"]
GEO = {"stepped": "Sprungbalken", "uniform": "Gleichförmiger Balken"}
NAMES = {"deeponet": "DeepONet", "pinn": "PINN"}
ACT = {"tanh": "tanh", "silu": "SiLU", "softplus": "Softplus"}
OPT = {"lbfgs": "L-BFGS", "adam": "Adam", "hybrid": "Adam → L-BFGS"}
INK = "#173348"
COLORS = ["#007468", "#b64714", "#5a58aa"]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def num(x, n=4):
    return f"{x:.{n}f}".replace(".", ",")


def table(headers, rows):
    def line(values):
        return "| " + " | ".join(map(str, values)) + " |"
    return "\n".join([line(headers), line(["---"] + ["---:"]*(len(headers)-1)),
                      *[line(row) for row in rows]])


def validate(out):
    candidates = pd.read_csv(out / "candidates.csv").rename(columns={"id": "candidate"})
    choices = pd.read_csv(out / "choices.csv")
    fits = pd.read_csv(out / "fit_status.csv")
    runs = pd.read_csv(out / "validation.csv")
    require(len(fits) == 306 and (fits.flag >= 0).all(), "Missing or failed final fit")
    require(not fits.duplicated(ID + ["seed"]).any(), "Duplicate final fit")
    require(len(choices) == 102 and choices[KEY].drop_duplicates().shape[0] == 102, "Invalid choices")
    require(not candidates.duplicated(ID).any() and not runs.duplicated(
        ID + ["seed", "fold", "budget"]).any(), "Repeated candidate or fold")
    require(np.isfinite(runs.select_dtypes("number")).all().all() and (runs.flag >= 0).all(),
            "Invalid CV values")
    require(set(runs.fold) == {1, 2, 3, 4} and set(runs.seed) == {42, 43, 44}, "Unexpected folds or seeds")
    require(runs.budget.isin([600, 2500]).all() and runs.iterations.le(runs.budget).all(),
            "Unexpected fit budget")
    scores = runs.groupby(ID + ["budget"], as_index=False).agg(
        n=("mapePct", "size"), cvMapePct=("mapePct", "mean"), cvP95Pct=("p95Pct", "mean"),
        cvLambdaPct=("lambdaMapePct", "mean"), seconds=("seconds", "mean"),
        calls=("calls", "mean"), iterations=("iterations", "mean"), parameters=("parameters", "mean"))
    seed = runs.groupby(ID + ["budget", "seed"], as_index=False).mapePct.mean()
    spread = seed.groupby(ID + ["budget"], as_index=False).agg(
        minSeedPct=("mapePct", "min"), maxSeedPct=("mapePct", "max"))
    scores = scores.merge(spread, on=ID+["budget"], validate="1:1").merge(
        candidates, on=ID, how="outer", validate="m:1", indicator=True)
    require(scores._merge.eq("both").all(), "Inconsistent search space")
    scores = scores.drop(columns="_merge")
    screen = (scores.nTrain == 384) & (scores.budget == 600)
    require(scores.n.eq(np.where(screen, 4, 12)).all() and
            runs.loc[(runs.nTrain == 384) & (runs.budget == 600), "seed"].eq(42).all(),
            "Incomplete screen or repeated validation")
    require(scores.loc[scores.nTrain != 384, "budget"].eq(600).all(), "Unexpected small-set budget")
    require(scores[scores.nTrain != 384].groupby(KEY).size().eq(8).sum() == 64, "Small panels")
    confirmed = scores[~screen].sort_values(["cvMapePct", "cvP95Pct", "candidate"])
    winners = confirmed.drop_duplicates(KEY)
    match = choices[choices.method != "control"].merge(winners, on=ID+CFG+["budget"], validate="1:1")
    require(len(match) == 68 and np.allclose(match.cvMapePct_x, match.cvMapePct_y, atol=1e-12)
            and np.allclose(match.cvP95Pct_x, match.cvP95Pct_y, atol=1e-12), "CV winners disagree")
    for (_, _), subset in scores[screen].groupby(["geometry", "method"]):
        grid = subset[subset.candidate.between(25, 114)]
        expected = set(product(range(1, 6), [32, 64], ACT, OPT))
        require(set(zip(grid.depth, grid.width, grid.activation, grid.optimizer)) == expected,
                "Unbalanced activation grid")
        require(subset.shape[0] > 114, "Missing local refinement")
        order = subset.sort_values(["cvMapePct", "cvP95Pct", "candidate"])
        ids = set(order.head(5).candidate) | {1}
        for field in [order.optimizer, order.activation, order.depth == 1]:
            ids.update(order.groupby(field).head(1).candidate)
        actual = confirmed[(confirmed.nTrain == 384) & (confirmed.geometry == order.geometry.iloc[0])
                           & (confirmed.method == order.method.iloc[0])]
        require(set(actual.candidate) == ids, "Wrong promotions")
    scores.to_csv(out / "cv_results.csv", index=False, float_format="%.12g")
    return scores[scores.nTrain == 384], runs, fits


def effects(grid):
    axes = ["depth", "width", "activation", "optimizer"]
    rows = []
    for (g, m), part in grid.groupby(["geometry", "method"]):
        for factor in axes:
            other = [x for x in axes if x != factor]
            pivot = part.pivot(index=other, columns=factor, values="cvMapePct")
            reference = {"depth": 1, "width": 32, "activation": "tanh", "optimizer": "lbfgs"}[factor]
            for level in pivot.columns:
                diff = pivot[level] - pivot[reference]
                rows.append([g, m, factor, level, reference, len(diff), int((diff < 0).sum()),
                             diff.median(), pivot[level].median(), pivot[level].min()])
    return pd.DataFrame(rows, columns=["geometry", "method", "factor", "level", "reference",
                                       "comparisons", "wins", "medianDeltaPP", "medianPct", "bestPct"])


def chart(out, grid):
    fig, axes = plt.subplots(2, 2, figsize=(11.8, 8.2))
    fig.subplots_adjust(left=.085, right=.97, bottom=.105, top=.8, hspace=.45, wspace=.23)
    fig.text(.035, .945, "Helfen zusätzliche Schichten?", fontsize=19, weight="bold", color=INK)
    fig.text(.035, .90, "Validierungs-MAPE in %   ·   Median über 32 und 64 Neuronen sowie drei Optimierer",
             fontsize=11, color="#496576")
    for row, m in enumerate(NAMES):
        for col, g in enumerate(GEO):
            ax = axes[row, col]
            panel = grid[(grid.method == m) & (grid.geometry == g)]
            for (a, title), color in zip(ACT.items(), COLORS):
                s = panel[panel.activation == a].groupby("depth").cvMapePct.median()
                ax.plot(s.index, s, label=title, marker="o", lw=2.2, color=color)
            ax.set_title(f"{NAMES[m]}  ·  {GEO[g]}", loc="left", fontsize=12, weight="bold", color=INK)
            ax.spines[:].set_visible(False)
            ax.grid(axis="y", color="#dce5eb")
            ax.set_axisbelow(True)
            ax.set_xticks(range(1, 6))
            ax.tick_params(length=0, pad=6, colors=INK)
            ax.yaxis.set_major_formatter(lambda y, _: num(y, 3 if g == "stepped" else 4))
            ax.set_ylim(bottom=0)
            if row:
                ax.set_xlabel("Versteckte Schichten", color=INK)
    fig.legend(*axes[0, 0].get_legend_handles_labels(), loc="upper right",
               bbox_to_anchor=(.98, .986), frameon=False, ncol=3)
    fig.savefig(out / "depth.png", dpi=170)
    plt.close(fig)


def config(r):
    return f"{int(r.depth)} × {int(r.width)} · {ACT[r.activation]}"


def settings(r):
    if r.method == "pinn":
        kind = f"β = {num(r.beta, 3).rstrip('0').rstrip(',')}"
    else:
        query = {"local": "lokale Abfrage", "rank": "nur Rang", "family": "Familie und Ordnung"}
        kind = f"p = {int(r.latent)}, {query[r.query]}"
    ridge = f"{r.ridge:.5f}".rstrip("0").replace(".", ",")
    return f"{kind}, L2 = {ridge}"


def build(out):
    scores, runs, fits = validate(out)
    screen = scores[scores.budget == 600]
    grid = screen[screen.candidate.between(25, 114)]
    comparisons = effects(grid)
    comparisons.to_csv(out / "factor_effects.csv", index=False, float_format="%.12g")
    chart(out, grid)
    target = np.where(fits.nTrain == 384, 2500, 600)
    at_limit = int((fits.iterations == target).sum())
    parts = ["# Wie viel Netz braucht der Balken?",
             "[Vergleich der sieben Verfahren](REPORT.md) · [Versuchsplan und Reproduktion]"
             "(../../workflows/frequency_sweep/README.md) · [Alle Kandidaten](cv_results.csv) · "
             "[Paarweise Faktorvergleiche](factor_effects.csv)",
             f"Vier getrennte Suchen mit je 384 Trainingsbalken umfassen {len(screen)} Konfigurationen. "
             f"{len(scores)-len(screen)} davon wurden mit drei Starts und dem längeren Budget geprüft. "
             f"Einschließlich der kleineren Trainingsmengen liefen {len(runs):,} Validierungsfits "
             f"und {len(fits)} abschließende Fits.".replace(",", "."),
             "Die folgenden Fehler stammen ausschließlich aus der vierfachen Kreuzvalidierung. "
             "Kleinere Werte sind besser. Die Tiefenangabe zählt beim DeepONet die versteckten "
             "Schichten des Branch-Netzes. Sein Trunk bleibt bei tanh.",
             "![Tiefe und Aktivierung](depth.png)",
             "Jeder Punkt fasst sechs Kombinationen aus Breite und Optimierer zusammen. Die vier "
             "Diagramme haben unterschiedliche Skalen. Die Ranglisten darunter vergleichen einzelne "
             "Modelle und können daher von diesem typischen Verlauf abweichen."]
    for g, m in product(GEO, NAMES):
        a = scores[(scores.geometry == g) & (scores.method == m)]
        quick = a[a.budget == 600].set_index("candidate")
        rank = a[a.budget == 2500].sort_values(["cvMapePct", "cvP95Pct", "candidate"])
        best = rank.iloc[0]
        d = comparisons[(comparisons.geometry == g) & (comparisons.method == m)]
        dep = d[d.factor == "depth"].sort_values("level")
        lower = dep.loc[dep.medianPct.idxmin()]
        wide = d[(d.factor == "width") & (d.level == 64)].iloc[0]
        parts += [f"## {GEO[g]} · {NAMES[m]}",
                  f"Gewählt wurde **{config(best)}** mit {OPT[best.optimizer]} und {settings(best)}. "
                  f"Die Frequenz-MAPE beträgt {num(best.cvMapePct)} %, das P95 {num(best.cvP95Pct)} % "
                  f"und die Eigenwert-MAPE {num(best.cvLambdaPct)} %.",
                  f"Im vollständigen Raster lag der niedrigste Median bei Tiefe {lower.level} "
                  f"({num(lower.medianPct)} %). Bei sonst gleichen Einstellungen waren 64 Neuronen "
                  f"in {wide.wins} von 45 Vergleichen genauer als 32. Netze mit fünf Schichten "
                  f"schlugen das jeweilige Einschichtnetz in {int(dep.iloc[-1].wins)} von 18 Vergleichen.",
                  table(["Tiefe", "Median (%)", "Bestwert (%)", "Siege gegen Tiefe 1"],
                        [[r.level, num(r.medianPct), num(r.bestPct), f"{r.wins}/18" if r.level != 1 else "–"]
                         for r in dep.itertuples()]),
                  "Die Aktivierungen und Optimierer werden jeweils bei identischer Tiefe, Breite und "
                  "identischer Einstellung des übrigen Faktors verglichen. Δ ist die mediane "
                  "gepaarte Differenz in Prozentpunkten.",
                  table(["Faktor", "Referenz", "Median (%)", "Δ", "Siege"],
                        [[(ACT|OPT)[r.level], (ACT|OPT)[r.reference], num(r.medianPct),
                          num(r.medianDeltaPP, 5), f"{r.wins}/30" if r.level != r.reference else "–"]
                         for r in d[d.factor.isin(["activation", "optimizer"])].itertuples()]),
                  f"### Finale mit {len(rank)} Kandidaten",
                  "Die Spalte „600“ beruht auf Start 42. „2.500“ mittelt über 42, 43 und 44. "
                  "Beide Spalten sind Frequenzfehler in %. Die Spanne umfasst die drei Startmittel. "
                  "Die letzte Spalte zeigt Sekunden je Validierungsfit bei paralleler Ausführung.",
                  table(["ID", "Netz", "Optimierer", "Parameter", "600", "2.500", "Spanne", "s"],
                        [[r.candidate, config(r), OPT[r.optimizer] + (f" ({num(r.rate, 3)})" if r.rate else ""),
                          settings(r), num(quick.loc[r.candidate, "cvMapePct"]), num(r.cvMapePct),
                          f"{num(r.minSeedPct)}–{num(r.maxSeedPct)}", num(r.seconds, 2)] for r in rank.itertuples()])]
    parts += ["## Einordnung",
              f"Von {len(fits)} abschließenden Trainingsläufen erreichten {at_limit} die vorgegebene "
              "Schrittzahl. Adam läuft eine feste Anzahl von Schritten. Bei L-BFGS und dem "
              "Hybrid bedeutet das Erreichen des Limits, dass ein längeres Training die "
              "Rangfolge noch verändern könnte. Die Studie vergleicht feste Rechenbudgets.",
              "Ein Sieg zählt nur bei kleinerem Fehler. Die 90 Rastervarianten pro Reihe sind vollständig "
              "gekreuzt. Sie nutzen dieselben vier Folds, eine Initialisierung und 600 Schritte als Obergrenze. "
              "Die übrigen Kandidaten untersuchen gezielt Breite, Regularisierung, Physikgewicht oder Basis. "
              "Sie fließen nur in die Modellauswahl ein. Die beobachteten Unterschiede sind deskriptiv.",
              "Die Vorrunde und das Finale teilen sich Folds und einen Start. Ein Unterschied zwischen "
              "den Spalten 600 und 2.500 kann auch an der Initialisierung liegen. Die Auswahl aus vielen "
              "Versuchen kann den besten Validierungsfehler zu günstig erscheinen lassen. Für die "
              "Entscheidung zählen deshalb die gesondert ausgewerteten Balken.",
              "[Einzelne Fits](validation.csv) · [Gewinner je Auswahl](choices.csv) · "
              "[Finale Trainingsläufe](fit_status.csv)"]
    (out / "VERFAHREN.md").write_text("\n\n".join(parts)+"\n", encoding="utf-8")


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    build(parser.parse_args().out)
