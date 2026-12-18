"""Reproduce the archived scores, then compare seven fixed families on paired beams."""
from itertools import combinations
from pathlib import Path
import sys

import numpy as np
import pandas as pd

# The two previous workflows also have a report.py. Keep their imports local.
search_path = sys.path.copy()
try:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "frequency_neural"))
    from analyze import BASE, DEFAULT_OUT as PILOT, fa, neural_arrays, summarize
finally:
    sys.path[:] = search_path

NEW = ["deeponet", "pinn"]
METHODS = [*fa.METHODS, *NEW]
GEO = ["uniform", "stepped"]
FULL = 384


def load_runs(out):
    """Cross-check MATLAB metrics, fold design, pair labels and training selections."""
    fa.require(out.resolve() not in (BASE.resolve(), PILOT.resolve()), "Use a new experiment directory")
    test = pd.read_csv(BASE / "test.csv")
    cases = fa.check_design(test)
    fa.check_training(BASE, test)
    costs = pd.read_csv(BASE / "costs.csv")
    fa.check_costs(costs)
    fa.check_validation(BASE, costs)
    winners = (costs[(costs.nTrain == FULL) & costs.method.isin(fa.METHODS)]
               .sort_values(["cvMapePct", "cvP95Pct", "candidate"])
               .drop_duplicates(["geometry", "method"]))
    fa.require(winners.variant.eq("modes").all(), "Historical CV winners differ from modes")
    choices = pd.read_csv(out / "choices.csv")
    arrays = neural_arrays(out, cases)
    key = fa.KEY + ["candidate"]
    fa.same_index(choices, key, pd.MultiIndex.from_frame(arrays[0][key].drop_duplicates()),
                  "choices.csv vs predicted runs")
    pin = choices[choices.method == "pinn"].sort_values(fa.KEY).reset_index(drop=True)
    control = choices[choices.method == "control"].sort_values(fa.KEY).reset_index(drop=True)
    common = ["geometry", "nTrain", "selection", "width"]
    common += [s for s in ("depth", "activation", "optimizer", "rate", "ridge", "budget")
               if s in choices]
    fa.require(pin[common].equals(control[common]) and pin.beta.gt(0).all() and control.beta.eq(0).all(),
               "Control must match the PINN without physics")
    cv = pd.concat([winners, choices[choices.method.isin(NEW) & (choices.nTrain == FULL)]])
    fa.require(np.isfinite(cv[["cvMapePct", "cvP95Pct"]]).all().all(), "Incomplete CV")
    new, new_ranks, losses = summarize(out, cases, *arrays)
    groups = fa.diagnostics(arrays[0], cases, arrays[3])
    del arrays
    _, _, pilot = summarize(PILOT, cases, *neural_arrays(PILOT, cases))
    for (g, n, m), v in pilot.items():
        if m in NEW:
            losses[g, n, m + "_v1"] = v
    arrays = fa.prediction_arrays(BASE, cases, costs)
    old, old_ranks, archive = summarize(BASE, cases, *arrays)
    groups = pd.concat([groups, fa.diagnostics(arrays[0], cases, arrays[3])])
    scores = pd.concat([old, new]).sort_values(fa.SUMMARY)
    ranks = pd.concat([old_ranks, new_ranks]).sort_values(fa.SUMMARY + ["rank"])
    return scores, ranks, groups, archive | losses, cases["stepped"], cv


def paired(losses, case, *, sizes=fa.SIZES, include_pilot=True, split="main"):
    """Use one sample of whole beam pairs for all contrasts and joint rankings."""
    strata = case.loc[case.split == split, "group"].to_numpy()
    fa.require(len(strata) > 0 and FULL in sizes, "Missing test pairs or full-size fits")
    rng = np.random.default_rng(fa.BOOT_SEED)
    weights = np.zeros((fa.NBOOT, len(strata)))
    for h in np.unique(strata):
        size = (strata == h).sum()
        weights[:, strata == h] = rng.multinomial(size, np.full(size, 1/size), size=fa.NBOOT)
    methods = METHODS + ["control"]
    contrasts = [*combinations(METHODS, 2), ("control", "pinn")]
    if include_pilot:
        methods.extend(m + "_v1" for m in NEW)
        contrasts.extend((m + "_v1", m) for m in NEW)
    rows, draws = [], []
    for g in GEO:
        for n in sizes:
            values = np.stack([losses[g, n, m] for m in methods], axis=1)
            boot = (weights @ values.reshape(len(strata), -1) / len(strata)).reshape(
                fa.NBOOT, len(methods), 2)
            if n == FULL:
                draws.append(boot[:, :len(METHODS), 0])
            for a, b in contrasts:
                i, j = methods.index(a), methods.index(b)
                diff = values[:, j] - values[:, i]
                lo, hi = np.quantile(boot[:, j] - boot[:, i], [.025, .975], axis=0)
                rows.append([g, n, split, a, b, len(strata),
                             *[x for k in range(2) for x in
                               (values[:, i, k].mean(), values[:, j, k].mean(), diff[:, k].mean(),
                                lo[k], hi[k], (diff[:, k] < 0).sum())]])
    columns = ["geometry", "nTrain", "split", "methodA", "methodB", "nPairs", "mapeAPct",
               "mapeBPct", "deltaPP", "lo95PP", "hi95PP", "nPairsBetterB", "lambdaMapeAPct",
               "lambdaMapeBPct", "lambdaDeltaPP", "lambdaLo95PP", "lambdaHi95PP", "lambdaPairsBetterB"]
    return pd.DataFrame(rows, columns=columns), np.stack(draws, axis=1)


def places(mape, tail):
    """Order within each geometry by MAPE then P95. Ties in mean rank favor stepped."""
    tail = np.broadcast_to(tail, mape.shape)
    ranks = np.lexsort((tail, mape)).argsort() + 1
    joint = np.lexsort((tail[..., 1, :], mape[..., 1, :], ranks.mean(axis=-2))).argsort() + 1
    return ranks, joint


def scaling(out):
    """Validate all four transformations for each fitted seed before averaging."""
    data = pd.read_csv(out / "scaling.csv")
    columns = ["geometry", "method", "seed", "change"]
    changes = ["length", "young", "density", "combined"]
    target = pd.MultiIndex.from_product([GEO, NEW + ["control"], [42, 43, 44], changes], names=columns)
    fa.same_index(data, columns, target, "scaling.csv")
    metrics = data[["mapePct", "p95Pct", "maxPct"]].to_numpy()
    fa.require(np.isfinite(metrics).all() and (metrics >= 0).all() and
               (metrics[:, :2] <= metrics[:, 2:]).all(), "Invalid scaling errors")
    return data.groupby(["geometry", "method", "change"]).mapePct.mean().unstack()[changes]


def pilot_long():
    """Longer pilot fits have archived aggregate statistics only."""
    data = pd.read_csv(PILOT / "long_budget.csv")
    data = data[(data.nTrain == FULL) & data.method.isin(NEW) & (data.split == "main")]
    columns = ["geometry", "method", "seed"]
    target = pd.MultiIndex.from_product([GEO, NEW, [42, 43, 44]], names=columns)
    fa.same_index(data, columns, target, "long_budget.csv")
    fa.require(np.isfinite(data.mapePct).all() and data.flag.ge(0).all(), "Invalid pilot continuation")
    return data.groupby(["geometry", "method"]).mapePct.mean()


def ranking(scores, cv, draws, *, split="main"):
    """Shape of all ranking arrays is [optional bootstrap, geometry, method]."""
    main = scores[(scores.nTrain == FULL) & (scores.split == split)]
    test = main[(main.variant == "modes") & main.method.isin(METHODS)]
    index = pd.MultiIndex.from_product([GEO, METHODS], names=["geometry", "method"])
    if cv is not None:
        test = test.merge(cv[["geometry", "method", "cvMapePct", "cvP95Pct"]], validate="1:1",
                          on=["geometry", "method"])
    fa.same_index(test, list(index.names), index, "Joint ranking")
    data = test.set_index(list(index.names)).loc[index]

    def matrix(name):
        return data[name].to_numpy().reshape(len(GEO), len(METHODS))

    mape, tail = matrix("mapePct"), matrix("p95Pct")
    ranks, joint = places(mape, tail)
    boot_ranks, boot_joint = places(draws, tail)
    table = pd.DataFrame({"method": METHODS, "overallRank": joint, "meanRank": ranks.mean(axis=0),
                          "bootstrapTop3Pct": (boot_joint <= 3).mean(axis=0) * 100})
    if cv is not None:
        table["cvOverallRank"] = places(matrix("cvMapePct"), matrix("cvP95Pct"))[1]
    beam = main[main.method == "beam"].set_index("geometry")
    if set(beam.index) == set(GEO):
        ratio = (mape / beam.loc[GEO, "mapePct"].to_numpy()[:, None]).mean(axis=0)
        table["meanRatio1D"] = ratio
        table["ratioRank"] = np.lexsort((mape[1], ratio)).argsort() + 1
    for i, g in enumerate(GEO):
        table[g + "Rank"] = ranks[i]
        table[g + "MapePct"] = mape[i]
        if cv is not None:
            table[g + "CvMapePct"] = matrix("cvMapePct")[i]
        table[g + "Lo95Pct"], table[g + "Hi95Pct"] = np.quantile(draws[:, i], [.025, .975], axis=0)
        table[g + "Top3Pct"] = (boot_ranks[:, i] <= 3).mean(axis=0) * 100
    return table.sort_values("overallRank")


def analyze_sweep(out):
    scores, ranks, groups, losses, case, cv = load_runs(out)
    contrasts, draws = paired(losses, case)
    order = ranking(scores, cv, draws)
    for name, table in [("summary", scores), ("by_rank", ranks), ("subgroups", groups),
                        ("paired", contrasts), ("ranking", order)]:
        table.to_csv(out / f"{name}.csv", index=False, float_format="%.12g")
    return scores, ranks, contrasts, order
