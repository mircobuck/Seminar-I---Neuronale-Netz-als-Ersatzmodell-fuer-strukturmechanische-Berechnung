"""Verify the frozen seven-model ranking on 384 new, paired 3D FEM cases."""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path

import numpy as np
import pandas as pd

from comparison import BASE, PILOT, FULL, GEO, METHODS, fa, paired, places, ranking
from report import ACCENTS, INK, MUTED, NAMES, TITLES, fmt, plt, table, top3


SPLIT = "confirmation"
PAIRS = np.arange(20001, 20385)
MODELS = METHODS + ["control"]
NEURAL = {"mlp", "pod_mlp", "deeponet", "pinn", "control"}


def check_files(out):
    """MATLAB seals predictions before solving the new FEM cases, then seals the labels."""
    for stem in ["confirmation_predictions", "confirmation"]:
        stamp = out / (stem+".sha256")
        if stamp.exists():
            raw = (out / (stem+".csv")).read_bytes()
            fa.require(sha256(raw).hexdigest() == stamp.read_text(encoding="utf-8-sig").strip(),
                       f"Changed file: {stem}.csv")


def references(out):
    """Check that the two geometries really form new, in-domain pairs."""
    data = pd.read_csv(out / "confirmation.csv")
    key = ["geometry", "pair"]
    fa.same_index(data, key, pd.MultiIndex.from_product([GEO, PAIRS], names=key),
                  "confirmation.csv")
    if (out / "confirmation_design.csv").exists():
        design = pd.read_csv(out / "confirmation_design.csv")
        fa.require(data[design.columns].set_index(key).sort_index().equals(
            design.set_index(key).sort_index()), "3D FEM inputs differ from prediction design")
    cases = {g: data[data.geometry == g].sort_values("pair").reset_index(drop=True)
             for g in GEO}
    u, s = cases["uniform"], cases["stepped"]
    dims = ["L_m", "b_m", "h1_m"]
    common = ["pair", "group", *dims, "E_Pa", "nu", "rho_kg_m3"]
    fa.require(u[common].equals(s[common]) and u.r.eq(1).all() and u.alpha.eq(.5).all(),
               "Inconsistent uniform/stepped pair")
    x = s[[*dims, "r", "alpha", "E_Pa", "nu", "rho_kg_m3"]].to_numpy()
    lo = [.60, .060, .080, .30, .10, 70e9, .25, 2700]
    hi = [1.2, .100, .140, .95, .90, 210e9, .35, 8900]
    fa.require(((x >= lo) & (x <= hi)).all(), "Confirmation case outside the design domain")
    group = np.digitize(s.r, np.linspace(.30, .95, 4)[1:-1])+1
    fa.require(np.array_equal(s.group, group) and s.group.value_counts().to_dict()
               == {1: 128, 2: 128, 3: 128}, "Incorrect ratio strata")
    history = pd.concat([pd.read_csv(p, usecols=dims)
                         for p in (BASE / "design.csv", PILOT / "fresh.csv")])
    all_dims = pd.concat([history, s[dims]], ignore_index=True).round(11)
    fa.require(not all_dims.duplicated().tail(len(s)).any(), "Repeated beam dimensions")
    hz = data[fa.columns("solidHz")].to_numpy()
    fa.require(np.isfinite(hz).all() and (hz > 0).all() and (np.diff(hz) >= 0).all(),
               "Invalid 3D FEM frequencies")
    fa.require(np.isfinite(data.seconds).all() and data.seconds.gt(0).all()
               and data.residual.between(0, 1e-6, inclusive="left").all(), "Invalid FEM diagnostics")
    return cases


def evaluate(out, cases):
    """Compute each run before averaging. A single loss per beam feeds the bootstrap."""
    pred = pd.read_csv(out / "confirmation_predictions.csv")
    key = ["geometry", "method", "seed", "pair"]
    fa.require(pred[key].notna().all().all() and np.isfinite(pred.seed).all()
               and not pred.duplicated(key).any(), "Missing or duplicate prediction key")
    ids = pd.MultiIndex.from_product([GEO, MODELS], names=key[:2])
    fa.same_index(pred[key[:2]].drop_duplicates(), key[:2], ids, "confirmation_predictions.csv")
    runs, losses = [], {}
    for (g, m), block in pred.sort_values(key).groupby(key[:2]):
        seeds = block.seed.unique()
        fa.require(np.array_equal(seeds, [42, 43, 44]) if m in NEURAL else len(seeds) == 1,
                   f"Invalid seeds for {g}/{m}")
        fa.require(np.array_equal(block.pair, np.tile(PAIRS, len(seeds))),
                   f"Missing or unexpected pairs for {g}/{m}")
        p = block[fa.columns("predHz")].to_numpy().reshape(len(seeds), len(PAIRS), 6)
        ref = cases[g][fa.columns("solidHz")].to_numpy()
        e, lam = 100*abs(p/ref-1), 100*abs((p/ref)**2-1)
        fa.require(np.isfinite(lam).all(), f"Nonfinite prediction error for {g}/{m}")
        losses[g, FULL, m] = np.column_stack([v.mean((0, 2)) for v in (e, lam)])
        for seed, y, error, eig in zip(seeds, p, e, lam):
            runs.append(dict(geometry=g, method=m, variant="modes", nTrain=FULL, split=SPLIT,
                             seed=seed, mapePct=error.mean(), medianPct=np.median(error),
                             p95Pct=np.quantile(error, .95, method="inverted_cdf"), maxPct=error.max(),
                             maeHz=abs(y-ref).mean(), allSixWithin1Pct=(error.max(1) <= 1).sum(),
                             unsortedBeams=(np.diff(y) < 0).any(1).sum(), nonpositive=(y <= 0).sum(),
                             lambdaMapePct=eig.mean(),
                             lambdaP95Pct=np.quantile(eig, .95, method="inverted_cdf")))
    runs = pd.DataFrame(runs)
    scores, _ = fa.overview(runs)
    eig = runs.groupby(fa.SUMMARY, as_index=False)[["lambdaMapePct", "lambdaP95Pct"]].mean()
    return runs, scores.merge(eig, on=fa.SUMMARY, validate="1:1"), losses


def comparison(out, scores, losses, stepped):
    pairs, draws = paired(losses, stepped.assign(split=SPLIT), sizes=[FULL],
                          include_pilot=False, split=SPLIT)
    board = ranking(scores, None, draws, split=SPLIT)
    old = pd.read_csv(out / "ranking.csv")
    fa.require(len(old) == len(METHODS) and set(old.method) == set(METHODS),
               "Invalid historical ranking")
    for key in ["overallRank", "uniformRank", "steppedRank"]:
        fa.require(sorted(old[key]) == list(range(1, len(METHODS)+1)), f"Invalid historical {key}")
    fa.require(old.bootstrapTop3Pct.between(0, 100).all()
               and np.isclose(old.bootstrapTop3Pct.sum(), 300), "Invalid historical Top 3 rates")
    tail = scores.pivot(index="geometry", columns="method", values="p95Pct").loc[GEO, METHODS]
    ranks, joint = places(draws, tail.to_numpy())
    front = [METHODS.index(m) for m in board.method.head(4)]
    stable = 100 * (joint[:, front[:3]] <= 3).all(axis=1).mean()
    gap = (ranks[:, :, front[3]]-ranks[:, :, front[2]]).mean(axis=1)
    interval = np.quantile(gap, [.025, .975], method="inverted_cdf")
    keep = ["overallRank", "uniformRank", "steppedRank", "bootstrapTop3Pct",
            "uniformMapePct", "steppedMapePct"]
    prior = old.set_index("method")[keep].rename(columns=lambda k: "old"+k[0].upper()+k[1:])
    return board.join(prior, on="method", validate="1:1"), pairs, stable, interval


def chart(out, board):
    fig, (left, right) = plt.subplots(1, 2, figsize=(11, 5.2), width_ratios=[1.35, 1])
    fig.subplots_adjust(left=.01, right=.985, bottom=.08, top=.74, wspace=.06)
    fig.text(.028, .91, "Wie stabil bleibt die Auswahl?", size=19, weight="bold", color=INK)
    fig.text(.03, .845, "Gesamtrang bei je 384 Testpaaren   ·   Der graue Strich rechts zeigt "
             "den früheren Anteil unter den ersten drei.", size=11, color=MUTED)
    for ax in (left, right):
        ax.set_ylim(7.5, .5)
        ax.set_axis_off()
    left.set_xlim(-.84, 1.84)
    for x, label in enumerate(["Bisheriger Test", "Bestätigung"]):
        left.text(x, .23, label, size=12, ha="center", color=INK, weight="bold")
    left.axhline(3.5, color="#acbfc8", ls="--", lw=1)
    right.set_xlim(0, 122)
    right.text(0, .23, "Top 3 im Bootstrap der Bestätigung", size=12, color=INK, weight="bold")
    for r in board.itertuples():
        old, new = r.oldOverallRank, r.overallRank
        color = ACCENTS.get(r.method, INK)
        left.plot([0, 1], [old, new], color=color, lw=2, marker="o", ms=18)
        for x, y, offset, ha in [(0, old, -.10, "right"), (1, new, .10, "left")]:
            left.text(x, y, str(y), ha="center", va="center", color="white", weight="bold")
            left.text(x+offset, y, NAMES[r.method], ha=ha, va="center", color=color, size=11)
        right.barh(new, 100, height=.42, color="#ecf1f3")
        right.barh(new, r.bootstrapTop3Pct, height=.42, color=color)
        right.vlines(r.oldBootstrapTop3Pct, new-.31, new+.31, lw=2.8, color="#98a5af", clip_on=False)
        right.text(104, new, fmt(r.bootstrapTop3Pct, 1)+" %", va="center", color=color, size=11)
    fig.savefig(out / "confirmation.png", dpi=165)
    plt.close(fig)


def margins(board, pairs, stable, interval):
    rows = []
    for g in GEO:
        a, b = board.sort_values(g+"Rank").method.iloc[2:4]
        mid = pairs[(pairs.geometry == g) & pairs.methodA.isin([a, b]) & pairs.methodB.isin([a, b])].iloc[0]
        low, high = (mid.lo95PP, mid.hi95PP) if mid.methodA == a else (-mid.hi95PP, -mid.lo95PP)
        rows.append([TITLES[g], NAMES[a], NAMES[b], fmt(abs(mid.deltaPP), 5),
                     f"[{fmt(low, 5)}, {fmt(high, 5)}]", "ja" if low <= 0 <= high else "nein"])
    third, fourth = list(board.iloc[2:4].itertuples())
    gap = fourth.meanRank-third.meanRank
    rule = (f"Die Mittelränge unterscheiden sich um {fmt(gap, 1)}." if gap else
            "Bei gleichem Mittelrang entscheidet der kleinere Fehler am Sprungbalken.")
    return [
        "## Wo liegt die Grenze zwischen Platz 3 und 4?",
        f"Gesamtplatz 3 belegt **{NAMES[third.method]}** vor **{NAMES[fourth.method]}**. {rule} "
        f"Für dieses feste Modellpaar reicht das 95-%-Bootstrap-Intervall des Mittelrangabstands "
        f"von {fmt(interval[0], 1)} bis {fmt(interval[1], 1)}. Positive Werte sprechen für "
        f"{NAMES[third.method]}. In {fmt(stable, 1)} % der Stichproben schaffen es insgesamt "
        "dieselben drei Verfahren unter die ersten drei, unabhängig von ihrer Reihenfolge.",
        "Je Geometrie zeigt die Tabelle den Abstand der dort Dritt- und Viertplatzierten. "
        "Die Differenz ist die Frequenz-MAPE von Platz 4 minus Platz 3 in Prozentpunkten.",
        table(["Balken", "Platz 3", "Platz 4", "Abstand", "Gepaartes 95-%-Intervall", "Enthält null?"],
              rows),
    ]


def leading_pair(board, pairs):
    a, b = board.method.head(2)
    rows = []
    for g in GEO:
        p = pairs[(pairs.geometry == g) & pairs.methodA.isin([a, b]) & pairs.methodB.isin([a, b])].iloc[0]
        if p.methodA == a:
            diff, low, high = p.deltaPP, p.lo95PP, p.hi95PP
        else:
            diff, low, high = -p.deltaPP, -p.hi95PP, -p.lo95PP
        rows.append([TITLES[g], fmt(diff, 5), f"[{fmt(low, 5)}, {fmt(high, 5)}]",
                     "ja" if low <= 0 <= high else "nein"])
    return [
        "## Wie groß ist der Abstand an der Spitze?",
        f"Die Tabelle zeigt die Frequenz-MAPE von {NAMES[b]} minus {NAMES[a]} in Prozentpunkten. "
        f"Ein positiver Wert spricht für {NAMES[a]}. Schließt das Intervall null ein, lässt sich "
        "ein Vorsprung auf dieser Stichprobe statistisch nicht klar abgrenzen.",
        table(["Balken", "Abstand", "Gepaartes 95-%-Intervall", "Enthält null?"], rows),
    ]


def tail_diagnostic(out, board, cases):
    """Keep the original ranking and describe the large local errors separately."""
    data = pd.read_csv(out / "confirmation_predictions.csv")
    data = data[(data.geometry == "stepped") & data.method.isin(METHODS)].copy()
    data = data.merge(cases["stepped"], on=["geometry", "pair"], validate="m:1")
    err = 100 * abs(data[fa.columns("predHz")].to_numpy() / data[fa.columns("solidHz")].to_numpy() - 1)
    data["worstRank"] = err.argmax(axis=1) + 1
    data["maxPct"] = err.max(axis=1)
    data["meanPct"] = err.mean(axis=1)
    worst = data.loc[data.groupby("method").maxPct.idxmax()].set_index("method")
    worst = worst.loc[board.sort_values("steppedRank").method]
    means = data.groupby(["method", "group"]).meanPct.mean().unstack()
    worst = worst.join(means.rename(columns={1: "strongPct", 2: "middlePct", 3: "mildPct"}))
    worst.to_csv(out / "confirmation_extremes.csv", float_format="%.12g")
    peak = worst.loc[worst.maxPct.idxmax()]
    count = int((worst.pair == peak.pair).sum())
    scope = "allen sieben" if count == 7 else f"{count} von sieben"
    parts = [
        "## Wo entstehen große Einzelfehler?",
        f"Bei {scope} Verfahren liegt das Maximum am selben Sprungbalken "
        f"mit Paar-ID {int(peak.pair)}. Dort fällt die Höhe auf {fmt(100*peak.r, 1)} % der "
        f"Ausgangshöhe. Der Sprung liegt bei {fmt(100*peak.alpha, 1)} % der Länge.",
        "Die ersten drei Zahlenspalten zeigen die Frequenz-MAPE in % für jeweils 128 Balken "
        "im unteren, mittleren und oberen Drittel von h₂/h₁. Die letzten Spalten nennen den "
        "größten Einzelfehler über alle Balken, Ränge und Starts des jeweiligen Modells.",
        table(["Modell", "Stark", "Mittel", "Schwach", "Paar", "Rang", "Maximum (%)"],
              [[NAMES[r.Index], fmt(r.strongPct), fmt(r.middlePct), fmt(r.mildPct),
                r.pair, r.worstRank, fmt(r.maxPct, 3)] for r in worst.itertuples()]),
    ]
    if (out / "worst_mesh.csv").exists():
        mesh = pd.read_csv(out / "worst_mesh.csv")
        base = peak[fa.columns("solidHz")].to_numpy(float)
        change = 100 * abs(mesh.fineHz.to_numpy() / base - 1)
        fa.require(mesh.pair.eq(peak.pair).all() and np.array_equal(mesh["rank"], np.arange(1, 7))
                   and np.allclose(mesh.baseHz, base) and np.allclose(mesh.changePct, change)
                   and mesh.residual.between(0, 1e-6, inclusive="left").all(), "Mesh check mismatch")
        r = mesh.iloc[int(peak.worstRank)-1]
        parts.append(f"**Nachträgliche Netzprüfung für Paar {int(peak.pair)}.** Beim Übergang von "
                     f"Netzteiler 3 auf 4 ändert sich die Frequenz auf Rang {int(r['rank'])} "
                     f"von {fmt(r.baseHz, 2)} auf {fmt(r.fineHz, 2)} Hz. Über alle sechs Ränge "
                     f"beträgt die größte Änderung {fmt(change.max(), 3)} %. Sie ist deutlich "
                     "kleiner als die beobachteten Spitzenfehler. Diese Einzelprüfung belegt "
                     "keine Netzkonvergenz. Der Balken und die ursprünglichen 3D-Werte bleiben "
                     "in der Auswertung enthalten. [Netzvergleich](worst_mesh.csv) · "
                     "[Extremfälle und Eingaben](confirmation_extremes.csv)")
    return parts


def report(out, board, scores, pairs, cases, stable, interval):
    new = board.method.head(3).tolist()
    old = board.nsmallest(3, "oldOverallRank").method.tolist()
    if new == old:
        result = "Alle drei Verfahren behalten ihren Platz."
    elif set(new) == set(old):
        result = "Dieselben drei Verfahren erreichen die Top 3, ihre Reihenfolge ändert sich."
    else:
        added = [NAMES[m] for m in new if m not in old]
        result = " und ".join(added) + (" rückt" if len(added) == 1 else " rücken") + " in die Top 3."
    parts = [
        "# Bestätigungstest an 384 neuen Balkenpaaren",
        f"**Top 3 im unabhängigen Test**  \n{top3(board, 'overallRank')}",
        f"Im [explorativen Vergleich](REPORT.md) lautete die Reihenfolge "
        f"{top3(board, 'oldOverallRank')}. {result}",
        "[Architekturen und Optimierer](VERFAHREN.md) · [Versuchsplan und Reproduktion]"
        "(../../workflows/frequency_sweep/README.md)",
        "![Vergleich der Gesamtränge und Häufigkeiten unter den ersten drei](confirmation.png)",
        "Alle sieben Verfahren verwenden die bereits gewählten Modelle mit Modeninformation und "
        "384 Trainingsbalken je Geometrie. Beide Geometrien tragen je die Hälfte zum Mittelrang bei. "
        "Je Geometrie entscheidet die kleinere Frequenz-MAPE, dann das kleinere P95. Bei gleichem "
        "Mittelrang entscheiden MAPE und P95 am Sprungbalken.",
        table(["Gesamtplatz und Modell", "Gleichförmig", "Mit Sprung", "Mittelrang", "Top 3 im Bootstrap"],
              [[f"{r.overallRank}. {NAMES[r.method]}", r.uniformRank, r.steppedRank, fmt(r.meanRank, 1),
                fmt(r.bootstrapTop3Pct, 1)+" %"] for r in board.itertuples()]),
        *leading_pair(board, pairs),
        *margins(board, pairs, stable, interval),
        "## Fehler gegenüber der 3D-FEM",
        "Alle Fehler in %. Die MAPE misst die mittlere absolute relative Abweichung. "
        "P95 ist das 95. Perzentil der Fehler der ersten sechs Eigenfrequenzen. "
        "Für λ = (2πf)² wird der relative Fehler vor der Mittelung berechnet. Die Kontrolle "
        "mit ausgeschaltetem Physikterm bleibt außerhalb der Rangliste.",
    ]
    for g in reversed(GEO):
        data = scores[scores.geometry == g].set_index("method")
        ordered = board.sort_values(g+"Rank").method.tolist() + ["control"]
        row = pairs[(pairs.geometry == g) & (pairs.methodA == "control")].iloc[0]
        parts += [
            "### "+TITLES[g],
            table(["Modell", "MAPE f", "P95", "Maximum", "MAPE λ"],
                  [[NAMES[m], fmt(data.at[m, "mapePct"]), fmt(data.at[m, "p95Pct"]),
                    fmt(data.at[m, "maxPct"], 3), fmt(data.at[m, "lambdaMapePct"])] for m in ordered]),
            f"Die Differenz der Frequenz-MAPE von PINN minus Kontrolle beträgt {fmt(row.deltaPP, 5)} "
            f"Prozentpunkte mit einem gepaarten 95-%-Intervall von [{fmt(row.lo95PP, 5)}, "
            f"{fmt(row.hi95PP, 5)}]. Negative Werte sprechen für den Physikterm.",
        ]
    parts += tail_diagnostic(out, board, cases)
    residual = f"{max(t.residual.max() for t in cases.values()):.2e}".replace(".", ",")
    if (out / "benchmark.csv").exists():
        times = pd.read_csv(out / "benchmark.csv")
        key = ["geometry", "method"]
        fa.same_index(times, key, pd.MultiIndex.from_product([GEO, MODELS], names=key), "benchmark.csv")
        secs = times.set_index(key)[["predictSeconds", "batchSeconds"]]
        fa.require(np.isfinite(secs).all().all() and secs.gt(0).all().all(), "Invalid timings")
        parts += [
            "## Vorhersagezeit",
            "Millisekunden einschließlich 1D-Rechnung für das erste gespeicherte Modell je Verfahren. "
            "Beim Einzelfall zählt der Median von zwölf Fallmedianen aus je 30 Messungen nach Warmlauf. "
            "Die gemeinsame Rechnung für alle 384 Balken zeigt den Median aus drei Durchläufen.",
            table(["Modell", "Gleichförmig, einzeln", "Mit Sprung, einzeln", "Gleichförmig, 384", "Mit Sprung, 384"],
                  [[NAMES[m], *[fmt(1000*secs.at[(g, m), v], 2) for v in secs for g in GEO]]
                   for m in [*board.method, "control"]]),
        ]
    parts += [
        "## Aussagekraft",
        f"Die 768 neuen 3D-Rechnungen im bisherigen Parameterbereich haben ein maximales relatives "
        f"Residuum von {residual}. Das Basisnetz bleibt die Referenz. Die Ergebnisse gelten für "
        "diesen Rechenfall und erlauben keine direkte Aussage zur Genauigkeit an realen Bauteilen.",
        "Für die neuronalen Verfahren zählen die Fehler der Starts 42, 43 und 44 gleich stark. "
        "P95 ist der sortierte Wert an Position ⌈0,95 n⌉ je Lauf. Das Maximum gilt über alle Läufe. "
        "Die Vorhersagen bleiben in Originalreihenfolge.",
        "Die fünf bisherigen Verfahren verwenden ihre archivierten Gewichte. PINN und DeepONet "
        "hatten eine umfangreichere Hyperparametersuche. Für den Vergleich zählen die bei den "
        "jeweiligen Rechenbudgets erreichten Modelle. Das parametrische PINN nutzt die "
        "Skalierungsgesetze für Länge, E-Modul und Dichte als Physikterm.",
        "Der Bootstrap zieht 10.000-mal je 128 ganze Paare mit Zurücklegen aus jedem Drittel "
        "des Höhenverhältnisses (Start 20261213). Die Häufigkeiten messen die Empfindlichkeit "
        "gegenüber der Testauswahl bei festen Modellen. Die 95-%-Intervalle sind punktweise. "
        "Sie berücksichtigen weder neue Trainingsstichproben noch die nachträgliche Auswahl der "
        "Vergleiche zwischen Platz 3 und 4.",
        "[Rangliste](confirmation_ranking.csv) · [Kennzahlen](confirmation_summary.csv) · "
        "[Läufe](confirmation_runs.csv) · [Gepaarte Differenzen B − A](confirmation_paired.csv) · "
        "[3D-Referenzen](confirmation.csv) · [Einzelprognosen](confirmation_predictions.csv)",
    ]
    (out / "BESTAETIGUNG.md").write_text("\n\n".join(parts)+"\n", encoding="utf-8")


def confirm(out):
    check_files(out)
    cases = references(out)
    runs, scores, losses = evaluate(out, cases)
    board, pairs, stable, interval = comparison(out, scores, losses, cases["stepped"])
    for name, data in [("runs", runs), ("summary", scores), ("paired", pairs), ("ranking", board)]:
        data.to_csv(out / f"confirmation_{name}.csv", index=False, float_format="%.12g")
    chart(out, board)
    report(out, board, scores, pairs, cases, stable, interval)
    print("Confirmation written to", out / "BESTAETIGUNG.md")
    print(board[["method", "oldOverallRank", "overallRank", "bootstrapTop3Pct"]].to_string(index=False))


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    confirm(parser.parse_args().out)
