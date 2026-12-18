"""Recheck both frequency experiments and compare errors on the same beams."""
import argparse
from itertools import product
from pathlib import Path
import sys

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT / "experiments" / "frequency_v1"
DEFAULT_OUT = ROOT / "experiments" / "frequency_neural_v1"
sys.path.insert(0, str(ROOT / "workflows" / "frequency"))
import frequency_analysis as fa


NEW = ("deeponet", "pinn", "control")
SEEDS = (42, 43, 44)
COMPARISONS = [*product(("mlp", "gpr"), NEW), ("control", "pinn")]


def neural_arrays(folder, cases):
    """Validate all run IDs and pair labels before aligning any reference values."""
    data = pd.read_csv(folder / "predictions.csv").sort_values(fa.RUN + ["pair"])
    fa.require(data[fa.RUN].notna().all().all(), "Missing run identifiers")
    meta = data[fa.RUN].drop_duplicates(ignore_index=True)
    expected = pd.MultiIndex.from_tuples(
        [(g, m, "modes", n, selection, seed)
         for g, m, n in product(fa.GEOMETRIES, NEW, fa.SIZES)
         for selection in range(1, 2 if n == 384 else 5) for seed in SEEDS],
        names=fa.RUN[:-1])
    fa.same_index(meta, fa.RUN[:-1], expected, "Neural predictions.csv")
    fa.require((meta.groupby(fa.KEY).candidate.nunique() == 1).all(),
               "Candidate changes between final seeds")
    case = cases["stepped"]  # check_design verifies the common pair IDs, strata and splits.
    shape = (len(meta), len(case))
    fa.require((data.groupby(fa.RUN).size() == len(case)).all(), "Incomplete neural run")
    for key in ("pair", "split", "group"):
        fa.require((data[key].to_numpy().reshape(shape) == case[key].to_numpy()).all(),
                   f"Missing, duplicate or mislabeled test pair ({key})")
    pred = data[fa.columns("predHz")].to_numpy(float).reshape(*shape, 6)
    fa.require(np.isfinite(pred).all(), "Nonfinite neural predictions")
    ref = np.stack([cases[g][fa.columns("solidHz")].to_numpy() for g in meta.geometry])
    return meta, pred, np.abs(pred - ref), 100 * np.abs(pred / ref - 1)


def p95(values):
    """Nearest upper order statistic per run, with observations on axis 1."""
    k = int(np.ceil(.95 * values.shape[1])) - 1
    return np.partition(values, k, axis=1)[:, k]


def eigenvalue_errors(meta, cases, pred):
    # lambda = (2*pi*f)^2. The common factor cancels in the ratio.
    errors = np.empty_like(pred, dtype=float)
    for g, case in cases.items():
        rows = (meta.geometry == g).to_numpy()
        errors[rows] = 100 * np.abs((pred[rows] / case[fa.columns("solidHz")].to_numpy())**2 - 1)
    fa.require(np.isfinite(errors).all(), "Nonfinite eigenvalue errors")
    return errors


def summarize(folder, cases, meta, pred, hz, err):
    """Check all eight MATLAB metrics, then add lambda errors and rank diagnostics."""
    case = cases["stepped"]
    runs = fa.scores(folder, meta, pred, hz, err, case)
    summary, _ = fa.overview(runs)
    if folder == BASE:
        original = pd.read_csv(BASE / "summary.csv")
        pd.testing.assert_frame_equal(
            summary.set_index(fa.SUMMARY).sort_index(),
            original.set_index(fa.SUMMARY).sort_index(),
            check_dtype=False, check_exact=False, rtol=1e-8, atol=1e-8)

    lam = eigenvalue_errors(meta, cases, pred)
    eigen_runs, ranks = [], []
    for split, count in fa.SPLITS.items():
        mask = (case.split == split).to_numpy()
        flat = lam[:, mask].reshape(len(meta), -1)
        eigen_runs.append(meta.assign(split=split, lambdaMapePct=flat.mean(1),
                                      lambdaP95Pct=p95(flat)))
        for key, block in meta[meta.nTrain == 384].groupby(fa.MODEL):
            e, h, z = (x[block.index][:, mask] for x in (err, hz, lam))
            stats = zip(e.mean((0, 1)), p95(e).mean(0), e.max((0, 1)),
                        h.mean((0, 1)), z.mean((0, 1)), p95(z).mean(0))
            ranks.extend((*key, 384, split, rank, len(block), count, *values)
                         for rank, values in enumerate(stats, 1))
    eigen = (pd.concat(eigen_runs).groupby(fa.SUMMARY, as_index=False)
             [["lambdaMapePct", "lambdaP95Pct"]].mean())
    summary = summary.merge(eigen, on=fa.SUMMARY, validate="1:1")
    by_rank = pd.DataFrame(ranks, columns=fa.SUMMARY + [
        "rank", "nRuns", "nPairs", "mapePct", "p95Pct", "maxPct", "maeHz",
        "lambdaMapePct", "lambdaP95Pct"])
    main = (case.split == "main").to_numpy()
    # Average errors over the six ranks and all starts/selections, never predictions.
    losses = {key: np.column_stack([e[block.index][:, main].mean((0, 2)) for e in (err, lam)])
              for key, block in meta[meta.variant == "modes"].groupby(
                  ["geometry", "nTrain", "method"])}
    return summary, by_rank, losses


def paired(losses, case):
    """Pointwise percentile intervals, conditional on the fitted models."""
    strata = case.loc[case.split == "main", "group"].to_numpy()
    n = len(strata)
    rng = np.random.default_rng(fa.BOOT_SEED)
    weights = np.zeros((fa.NBOOT, n))
    for group in np.unique(strata):
        mask = strata == group
        h = mask.sum()
        weights[:, mask] = rng.multinomial(h, np.full(h, 1/h), size=fa.NBOOT)
    rows, differences = [], []
    for geometry, size, (a, b) in product(fa.GEOMETRIES, fa.SIZES, COMPARISONS):
        left, right = losses[geometry, size, a], losses[geometry, size, b]
        diff = right - left
        differences.append(diff)
        rows.append((geometry, size, "main", a, b, "modes", left[:, 0].mean(), right[:, 0].mean(),
                     diff[:, 0].mean(), int((diff[:, 0] < 0).sum()), n,
                     left[:, 1].mean(), right[:, 1].mean(), diff[:, 1].mean(),
                     int((diff[:, 1] < 0).sum())))
    table = pd.DataFrame(rows, columns=[
        "geometry", "nTrain", "split", "methodA", "methodB", "variant",
        "mapeAPct", "mapeBPct", "deltaPP", "nPairsBetterB", "nPairs",
        "lambdaMapeAPct", "lambdaMapeBPct", "lambdaDeltaPP", "lambdaPairsBetterB"])
    # One shared resample of whole beams for every contrast across both geometries.
    boot = weights @ np.column_stack(differences) / n
    lo, hi = np.quantile(boot, [.025, .975], axis=0)
    table.insert(9, "lo95PP", lo[::2])
    table.insert(10, "hi95PP", hi[::2])
    table["lambdaLo95PP"] = lo[1::2]
    table["lambdaHi95PP"] = hi[1::2]
    return table


def analyze(out):
    test = pd.read_csv(BASE / "test.csv")
    cases = fa.check_design(test)
    fa.check_training(BASE, test)
    new, new_ranks, losses = summarize(out, cases, *neural_arrays(out, cases))
    costs = pd.read_csv(BASE / "costs.csv")
    fa.check_costs(costs)
    old, old_ranks, archive = summarize(BASE, cases, *fa.prediction_arrays(BASE, cases, costs))
    contrasts = paired(archive | losses, cases["stepped"])
    summary = pd.concat([old, new]).sort_values(fa.SUMMARY)
    lookup = summary.set_index(fa.SUMMARY)
    for r in contrasts.itertuples():
        for side in ("A", "B"):
            metrics = lookup.loc[(r.geometry, getattr(r, "method"+side), r.variant, r.nTrain, r.split)]
            np.testing.assert_allclose([getattr(r, "mape"+side+"Pct"), getattr(r, "lambdaMape"+side+"Pct")],
                                       [metrics.mapePct, metrics.lambdaMapePct], rtol=1e-10)
    ranks = pd.concat([old_ranks, new_ranks]).sort_values(fa.SUMMARY + ["rank"])
    for name, table in [("summary", summary), ("by_rank", ranks), ("paired", contrasts)]:
        table.to_csv(out / f"{name}.csv", index=False, float_format="%.12g")
    print(f"Checked {new.nRuns.sum()} new and {old.nRuns.sum()} archived run/split scores. "
          f"Wrote {len(summary)} summaries, {len(ranks)} ranks and {len(contrasts)} contrasts.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT,
                        help="Folder containing neural predictions.csv and summary_matlab.csv")
    analyze(parser.parse_args().out)
