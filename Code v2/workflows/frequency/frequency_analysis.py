"""Independent checks and paired estimates for the frequency study. No model fitting."""
from itertools import product

import numpy as np
import pandas as pd
from scipy import stats

GEOMETRIES = ["uniform", "stepped"]
SPLITS = {"main": 384, "gap": 48, "extra": 48}
SIZES = [24, 48, 96, 192, 384]
METHODS = ["mlp", "rbf", "pod_mlp", "pod_gpr", "gpr"]
VARIANTS = ["direct", "scaled", "mf", "modes"]
NEURAL = {"mlp", "pod_mlp", "shared", "experts"}
CONTROLS = [("beam", "mf"), ("mean", "mf"), ("linear", "mf"),
            ("shared", "modes"), ("experts", "modes")]
MODELS = list(product(METHODS, VARIANTS)) + CONTROLS
MODEL = ["geometry", "method", "variant"]
KEY = MODEL + ["nTrain", "selection"]
RUN = KEY + ["seed", "candidate"]
SUMMARY = MODEL + ["nTrain", "split"]
POINTS = [0.2, 0.3, 0.5, 1.]
BOOT_SEED = 20261213
NBOOT = 10_000


def columns(prefix):
    return [f"{prefix}{i}" for i in range(1, 7)]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def same_index(data, key, expected, source):
    ix = pd.MultiIndex.from_frame(data[key])
    missing = expected.difference(ix)
    added = ix.difference(expected)
    require(ix.is_unique and not len(missing) and not len(added),
            f"{source}: duplicate or missing keys. Missing {list(missing[:3])}, extra {list(added[:3])}")


def check_design(test):
    require(set(test.geometry) == set(GEOMETRIES), "Missing or unexpected geometry")
    cases = {g: test[test.geometry == g].sort_values("pair").reset_index(drop=True)
             for g in GEOMETRIES}
    a, b = cases.values()
    require(a.pair.is_unique and not a.pair.isna().any(), "Nonunique pair IDs")
    common = ["pair", "split", "group", "L_m", "b_m", "h1_m", "E_Pa", "nu", "rho_kg_m3"]
    require(a[common].equals(b[common]), "Unpaired geometries or inconsistent pair attributes")
    require(b.split.value_counts().to_dict() == SPLITS, "Invalid split sizes")
    main = b[b.split == "main"]
    require(np.array_equal(np.sort(main.group.unique()), [1, 2, 3]) and
            (main.group.value_counts() == 128).all(), "Invalid main stratification")
    require(np.array_equal(main.group, np.digitize(main.r, np.linspace(.30, .95, 4)[1:-1])+1),
            "Step strength not consistent with r")
    for g, t in cases.items():
        ref = t[columns("solidHz")].to_numpy()
        require(np.isfinite(ref).all() and (ref > 0).all() and (np.diff(ref) >= 0).all(),
                f"Invalid 3D reference for {g}")
        freq = t[columns("beamHz")].to_numpy()
        require(np.isfinite(freq).all() and (freq > 0).all() and (np.diff(freq) >= 0).all(),
                f"Invalid 1D reference for {g}")
        modes = t[columns("mode1D")].to_numpy().ravel()
        require(pd.Series(modes).str.fullmatch(r"(?:By|Bz|T|A)[1-6]", na=False).all(),
                f"Unknown mode family in {g}")
    return cases


def design_index():
    return pd.MultiIndex.from_tuples(
        [(g, m, v, n, s) for g in GEOMETRIES for m, v in MODELS for n in SIZES
         for s in range(1, 2 if n == 384 else 5)], names=KEY)


def check_costs(costs):
    same_index(costs, KEY, design_index(), "costs.csv")
    tuned = costs.method.isin(METHODS)
    cv = ["cvMapePct", "cvP95Pct"]
    require(np.isfinite(costs.loc[tuned, cv]).all().all() and
            (costs.loc[tuned, cv] >= 0).all().all(), "Missing or invalid CV metric")
    require(costs.loc[~tuned, cv].isna().all().all(), "Unexpected CV entry for fixed model")
    # Ranking uses only the training CV, never the main, gap or extra values.
    return (costs[tuned].sort_values(["cvMapePct", "cvP95Pct", "candidate", "method", "variant"])
            .drop_duplicates(["geometry", "nTrain", "selection"]).sort_values(KEY))


def prediction_arrays(folder, cases, costs):
    """Align the 6-column matrix by run and pair, checking every key before reshaping."""
    wanted = RUN + ["split", "group", "pair"] + columns("predHz")
    p = pd.read_csv(folder/"predictions.csv", usecols=wanted,
                    dtype={k: "category" for k in ["geometry", "method", "variant", "split"]})
    for k in ["geometry", "method", "variant", "split"]:
        p[k] = p[k].cat.reorder_categories(sorted(p[k].cat.categories))
    size = sum(SPLITS.values())
    require(len(p) % size == 0, "Incomplete predictions")
    p.sort_values(RUN + ["pair"], inplace=True, ignore_index=True)
    meta = p.iloc[::size][RUN].reset_index(drop=True).copy()
    for k in MODEL:
        meta[k] = meta[k].astype(str)
    expected = pd.MultiIndex.from_tuples(
        [(*key, seed) for key in design_index()
         for seed in ([42, 43, 44] if key[1] in NEURAL else [0])], names=RUN[:-1])
    same_index(meta, RUN[:-1], expected, "predictions.csv")
    chosen = meta.merge(costs[KEY+["candidate"]], on=KEY, validate="m:1")
    require(chosen.candidate_x.equals(chosen.candidate_y) or
            np.allclose(chosen.candidate_x, chosen.candidate_y, equal_nan=True, atol=0, rtol=0),
            "Evaluated candidate differs from the training selection")
    for k in RUN:
        values = p[k].to_numpy().reshape(-1, size)
        require(((values == values[:, :1]) | pd.isna(values) & pd.isna(values[:, :1])).all(),
                f"Missing or duplicated prediction within a run ({k})")
    t = cases["stepped"]
    for k in ["pair", "split", "group"]:
        values = p[k].to_numpy().reshape(-1, size)
        require((values == t[k].to_numpy()).all(), f"Mismatch to test.csv in {k}")
    pred = p[columns("predHz")].to_numpy().reshape(-1, size, 6)
    require(np.isfinite(pred).all(), "Nonfinite predictions")
    err_hz = np.empty_like(pred, dtype=float)
    err = np.empty_like(err_hz)
    for g, t in cases.items():
        rows = (meta.geometry == g).to_numpy()
        ref = t[columns("solidHz")].to_numpy()
        xx = pred[rows]
        err_hz[rows] = abs(xx - ref)
        err[rows] = 100 * abs(xx / ref - 1)
        require(np.allclose(pred[rows & (meta.method == "beam").to_numpy()],
                            t[columns("beamHz")].to_numpy(), rtol=1e-10, atol=1e-8),
                "1D control differs from test frequencies")
    return meta, pred, err_hz, err


def scores(folder, meta, pred, hz, err, case):
    runs = []
    for split, n in SPLITS.items():
        ii = (case.split == split).to_numpy()
        e, p = err[:, ii], pred[:, ii]
        flat = e.reshape(len(meta), -1)
        k = int(np.ceil(.95 * flat.shape[1]))-1
        runs.append(meta.assign(
            split=split, mapePct=flat.mean(1), medianPct=np.median(flat, axis=1),
            p95Pct=np.partition(flat, k, axis=1)[:, k], maxPct=flat.max(1),
            maeHz=hz[:, ii].mean((1, 2)), allSixWithin1Pct=(e.max(2) <= 1).sum(1),
            unsortedBeams=(np.diff(p, axis=2) < 0).any(2).sum(1),
            nonpositive=(p <= 0).sum((1, 2))))
    results = pd.concat(runs, ignore_index=True)
    ref = pd.read_csv(folder/"summary_matlab.csv")
    keys = RUN+["split"]
    joined = results.merge(ref, on=keys, validate="1:1", how="outer", indicator=True)
    require((joined._merge == "both").all(), "MATLAB and Python run keys differ")
    for metric in results.columns.difference(keys):
        left, right = joined[metric+"_x"], joined[metric+"_y"]
        tolerance = 0 if metric in {"nonpositive", "unsortedBeams", "allSixWithin1Pct"} else 1e-8
        mask = ~np.isclose(left, right, rtol=tolerance, atol=tolerance)
        require(not mask.any(), f"Mismatch in {metric}: {joined.loc[mask, keys+[metric+'_x',metric+'_y']].head(2)}")
    return results


def overview(results):
    summary = results.groupby(SUMMARY).agg(
        nRuns=("mapePct", "size"), mapePct=("mapePct", "mean"), p95Pct=("p95Pct", "mean"),
        medianPct=("medianPct", "mean"), maxPct=("maxPct", "max"), maeHz=("maeHz", "mean"),
        allSixWithin1Pct=("allSixWithin1Pct", "mean"), unsortedBeams=("unsortedBeams", "mean"),
        nonpositive=("nonpositive", "mean"), minMapePct=("mapePct", "min"),
        maxMapePct=("mapePct", "max")).reset_index()
    threshold = []
    for keys, block in summary[summary.split == "main"].groupby(MODEL):
        for limit in POINTS:
            n = block.loc[block.mapePct < limit, "nTrain"].min()
            threshold.append((*keys, limit, n))
    return summary, pd.DataFrame(threshold, columns=MODEL+["thresholdPct", "firstN"])


def diagnostics(meta, cases, err):
    """N=384. Each rank retains its own 1D family assignment, also near crossings."""
    data = []
    for g, t in cases.items():
        rank = np.broadcast_to(np.arange(1, 7), (len(t), 6))
        family = t[columns("mode1D")].apply(lambda s: s.str[:-1]).to_numpy()
        levels = {"rank": rank, "family": family}
        if g == "stepped":
            place = np.digitize(t.alpha, np.linspace(.10, .90, 4)[1:-1])+1
            levels["strength"] = np.broadcast_to(t.group.to_numpy()[:, None], rank.shape)
            levels["position"] = np.broadcast_to(place[:, None], rank.shape)
        full = meta[(meta.nTrain == 384) & (meta.geometry == g)]
        groups = [(m, v, err[r.index]) for (m, v), r in full.groupby(["method", "variant"])]
        for split in SPLITS:
            subset = (t.split == split).to_numpy()[:, None]
            for axis, labels in levels.items():
                for label in np.unique(labels[subset.ravel()]):
                    mask = subset & (labels == label)
                    count, n = mask.any(1).sum(), mask.sum()
                    k = int(np.ceil(.95*n))-1
                    for m, v, errors in groups:
                        z = errors[:, mask]
                        data.append((g, m, v, split, axis, label, count, n, z.mean(),
                                     np.partition(z, k, axis=1)[:, k].mean(), z.max()))
    return pd.DataFrame(data, columns=MODEL+["split", "axis", "level", "nPairs", "nFreq",
                                           "mapePct", "p95Pct", "maxPct"])


def paired_analysis(meta, cases, err):
    """N=384 only. Shared bootstrap weights keep geometries, ranks and starts paired."""
    t = cases["stepped"]
    main = (t.split == "main").to_numpy()
    strata = t.loc[main, "group"].to_numpy()
    n = len(strata)
    weights = np.zeros((NBOOT, n))
    rng = np.random.default_rng(BOOT_SEED)
    for group in np.unique(strata):
        mask = strata == group
        h = mask.sum()
        weights[:, mask] = rng.multinomial(h, np.full(h, 1/h), size=NBOOT)
    keys = [(g, m, v) for g in GEOMETRIES for m, v in MODELS]
    losses = {key: err[rows.index][:, main].mean((0, 2))
              for key, rows in meta[meta.nTrain == 384].groupby(MODEL)}
    means = weights @ np.column_stack([losses[k] for k in keys]) / n
    boots = dict(zip(keys, means.T))

    def estimate(a, b):
        diff = losses[b]-losses[a]
        lo, hi = np.quantile(boots[b]-boots[a], [.025, .975])
        return losses[a].mean(), losses[b].mean(), diff.mean(), lo, hi, int((diff < 0).sum())

    labels = ["mapeAPct", "mapeBPct", "deltaPP", "lo95PP", "hi95PP", "nPairsBetterB"]
    effects = [(m, v, *estimate(("uniform", m, v), ("stepped", m, v))) for m, v in MODELS]
    geom = pd.DataFrame(effects, columns=["method", "variant"]+labels)
    contrasts = []
    for g, m in product(GEOMETRIES, METHODS):
        for a, b in zip(VARIANTS, VARIANTS[1:]):
            key_a, key_b = (g, m, a), (g, m, b)
            d = losses[key_b]-losses[key_a]
            # Stratified paired t statistic with a Satterthwaite approximation.
            # The fixed shares h/n also define the overall mean difference.
            groups = [d[strata == s] for s in np.unique(strata)]
            var = np.array([len(x)*x.var(ddof=1)/n**2 for x in groups])
            if var.sum() > 0:
                df = var.sum()**2 / sum(w*w/(len(x)-1) for w, x in zip(var, groups))
                p = 2*stats.t.sf(abs(d.mean())/np.sqrt(var.sum()), df)
            else:
                p = float(d.mean() == 0)
            contrasts.append((g, m, a, b, *estimate(key_a, key_b), p))
    table = pd.DataFrame(contrasts, columns=["geometry", "method", "from", "to"]+labels+["p"])
    order = np.argsort(table.p.to_numpy())
    corrected = np.maximum.accumulate(table.p.to_numpy()[order] * np.arange(len(order), 0, -1))
    table.loc[order, "pHolm"] = np.minimum(corrected, 1)
    return table, geom


def mesh_diagnostics(folder, test):
    mesh = pd.read_csv(folder/"mesh_checks.csv")
    wanted = []
    t = test[test.geometry == "stepped"]
    for s, group in [("main", 1), ("main", 2), ("main", 3), ("gap", None)]:
        pick = t[t.split == s]
        if group is not None:
            pick = pick[pick.group == group]
        for pair in sorted(pick.pair)[:2 if group else 6]:
            wanted.extend(product([s], [pair], GEOMETRIES, range(1, 7)))
    keys = ["split", "pair", "geometry", "rank"]
    same_index(mesh, keys, pd.MultiIndex.from_tuples(wanted, names=keys), "mesh_checks.csv")
    mesh = mesh.sort_values(keys).reset_index(drop=True)
    ref = test.set_index(keys[:-1]).loc[pd.MultiIndex.from_frame(mesh.iloc[::6][keys[:-1]])]
    require(np.allclose(mesh.referenceHz, ref[columns("solidHz")].to_numpy().ravel()),
            "Mesh reference differs from test")
    require((mesh.mode1D == ref[columns("mode1D")].to_numpy().ravel()).all(),
            "Invalid mesh mode labels")
    idx = mesh.matchedRank.to_numpy(int).reshape(-1, 6)
    require((np.sort(idx, axis=1) == np.arange(1, 7)).all(), "Nonbijective MAC assignment")
    fine = np.take_along_axis(mesh.fineHz.to_numpy().reshape(-1, 6), idx-1, axis=1).ravel()
    require(np.allclose(fine, mesh.matchedFineHz) and
            np.allclose(mesh.diffPct, 100*abs(mesh.baseHz/mesh.fineHz-1)) and
            np.allclose(mesh.matchedDiffPct, 100*abs(mesh.baseHz/fine-1)),
            "Incorrect mesh frequency difference or mapping")
    flags = ((mesh.macMatched < .90) | (mesh.macMargin < .10) | (mesh.gapPct < .10) |
             (mesh.dominanceBase < .50) | (mesh.dominanceFine < .50) |
             (mesh.familyBase != mesh.familyFine))
    require((mesh.ambiguous == flags).all(), "Inconsistent mode ambiguity flags")
    mesh["changed"] = mesh["rank"] != mesh.matchedRank
    mesh["disagree"] = mesh.mode1D.str[:-1] != mesh.familyBase
    mesh["repeatPct"] = 100*abs(mesh.baseHz/mesh.referenceHz-1)
    return mesh



def check_training(folder, test):
    training = pd.read_csv(folder/"training.csv")
    folds = pd.read_csv(folder/"folds.csv")
    all_cases = pd.concat([training, test], ignore_index=True)
    ref = pd.read_csv(folder/"design.csv")
    keys = ["geometry","pair"]
    check = all_cases[ref.columns].sort_values(keys).reset_index(drop=True)
    require(check.equals(ref.sort_values(keys).reset_index(drop=True)),
            "FEM inputs differ from the original paired design")
    require((training.split == "train").all() and len(training)==768 and
            not set(training.pair) & set(test.pair), "Training and test must remain disjoint")
    training = training[training.geometry == "stepped"].sort_values("pair")
    require(np.array_equal(training.pair, np.arange(1,385)), "Missing training pair IDs")
    stepped = all_cases[all_cases.geometry == "stepped"]
    require(not stepped[["L_m","b_m","h1_m"]].round(11).duplicated().any(), "Repeated geometry")
    common = ["L_m","b_m","h1_m","E_Pa","nu","rho_kg_m3"]
    lo = np.array([.60,.060,.080,70e9,.25,2700])
    hi = np.array([1.2,.100,.140,210e9,.35,8900])
    x = (stepped[common].to_numpy() - lo)/(hi-lo)
    extra = (stepped.split == "extra").to_numpy()
    require(np.all((x[~extra] >= -1e-10) & (x[~extra] <= 1+1e-10)),
            "Unexpected out-of-range case")
    offset = np.maximum(-x[extra], x[extra]-1)
    require(((offset > 0).sum(axis=1) == 1).all() and
            np.all((x[extra] < 0).sum(axis=0) == 4) and
            np.all((x[extra] > 1).sum(axis=0) == 4) and
            (offset.max(axis=1) >= .05).all() and (offset.max(axis=1) <= .10).all(),
            "Invalid extrapolation cases")
    expected = [(n,s,1+(96*(s-1)+j)%384) for n in SIZES for s in range(1,2 if n==384 else 5)
                for j in range(n)]
    names = ["nTrain","selection","pair"]
    same_index(folds, names, pd.MultiIndex.from_tuples(expected, names=names), "folds.csv")
    counts = folds.merge(training[["pair","group"]], on="pair", validate="m:1")
    counts = counts.groupby(["nTrain","selection","fold","group"]).size().reset_index(name="n")
    require(len(counts)==17*4*3 and (12*counts.n==counts.nTrain).all() and
            set(folds.fold)=={1,2,3,4} and folds.groupby("pair").fold.nunique().max()==1,
            "Incomplete stratification or changing folds")


def check_validation(folder, costs):
    cv = pd.read_csv(folder/"validation.csv")
    require(set(cv.status) <= {"ok","failed"} and not cv.duplicated(RUN+["fold"]).any(),
            "Invalid repeated CV observation or status")
    require(cv.fold.isin([1,2,3,4]).all() and cv.method.isin(METHODS).all(),
            "Unexpected validation fold or model")
    ok = cv.status == "ok"
    require(np.isfinite(cv.loc[ok,["mapePct","p95Pct"]]).all().all(), "Nonfinite CV score")
    candidates = cv.assign(valid=ok).groupby(KEY+["candidate","seed"], as_index=False).agg(
        n=("fold","size"), good=("valid","sum"),
        mape=("mapePct","mean"), tail=("p95Pct","mean"))
    require((candidates.n==4).all(), "Incomplete candidate fold set")
    valid = candidates[candidates.good==4]
    chosen = costs[costs.method.isin(METHODS)].copy()
    options = pd.read_csv(folder/"parameters.csv")
    screening = chosen[KEY].merge(options[["method","candidate"]], on="method")
    screening["seed"] = np.where(screening.method.isin(NEURAL), 42, 0)
    first = valid[valid.seed == 42].sort_values(["mape","tail","candidate"]).groupby(KEY).head(2)
    extra = pd.concat([first.assign(seed=j) for j in (43,44)], ignore_index=True)
    expected = pd.concat([screening,extra],ignore_index=True)
    same_index(candidates, RUN, pd.MultiIndex.from_frame(expected[RUN]), "validation.csv")
    check = chosen.merge(valid,on=KEY+["candidate"],how="left")
    agg = check.groupby(KEY,as_index=False).agg(
        starts=("seed","count"), score=("mape","mean"), cv=("cvMapePct","first"),
        p95=("tail","mean"), p95cv=("cvP95Pct","first"))
    require((agg.starts==np.where(agg.method.isin(NEURAL),3,1)).all() and
            np.allclose(agg.score,agg.cv,rtol=1e-8,atol=1e-9) and
            np.allclose(agg.p95,agg.p95cv,rtol=1e-8,atol=1e-9),
            "Chosen model does not reproduce the archived four-fold scores")
    finalists = valid.groupby(KEY+["candidate"],as_index=False).agg(
        n=("seed","size"), score=("mape","mean"), tail=("tail","mean"))
    finalists = finalists[finalists.n==np.where(finalists.method.isin(NEURAL),3,1)]
    winners = finalists.sort_values(["score","tail","candidate"]).drop_duplicates(KEY)
    compare = chosen.merge(winners,on=KEY,validate="1:1")
    require(len(compare)==len(chosen) and (compare.candidate_x==compare.candidate_y).all(),
            "Candidate choice disagrees with validation ranking")
    fits = pd.read_csv(folder/"fit_status.csv")
    fit_keys = [(row.id,j) for row in costs.itertuples() for j in
                ([42,43,44] if row.method in NEURAL else [0])]
    names = ["id","seed"]
    same_index(fits, names, pd.MultiIndex.from_tuples(fit_keys, names=names), "fit_status.csv")
    return (len(cv), int((~ok).sum()), int((ok & (cv.minFlag == 0)).sum()),
            int((ok & (cv.minFlag < 0)).sum()), int((fits.minFlag == 0).sum()),
            int((fits.minFlag < 0).sum()))


def check_break_even(bench):
    duration = bench[["fitSeconds","loadSeconds","predictSeconds","femSeconds",
                      "searchSeconds","referenceSeconds","batchSeconds","modelBytes"]]
    require(np.isfinite(duration).all().all() and (duration >= 0).all().all(),
            "Invalid benchmark data")
    savings = bench.femSeconds-bench.predictSeconds
    upfront = bench.fitSeconds+bench.loadSeconds
    for name, increment in [("breakEvenFit",0),("breakEvenSearch",bench.searchSeconds),
                            ("breakEvenAll",bench.referenceSeconds)]:
        upfront = upfront+increment
        expected = np.where(savings > 0, np.ceil(upfront/savings), np.inf)
        require(np.array_equal(bench[name],expected), f"Inconsistent {name}")

def analyse(folder):
    test = pd.read_csv(folder/"test.csv")
    cases = check_design(test)
    costs = pd.read_csv(folder/"costs.csv")
    best = check_costs(costs)
    check_training(folder, test)
    flags = check_validation(folder, costs)
    meta, pred, hz, err = prediction_arrays(folder, cases, costs)
    runs = scores(folder, meta, pred, hz, err, cases["stepped"])
    del pred, hz
    overview_table, thresholds = overview(runs)
    details = diagnostics(meta, cases, err)
    contrasts, geom = paired_analysis(meta, cases, err)
    picks = runs.merge(best, on=KEY+["candidate"], validate="m:1")
    mesh = mesh_diagnostics(folder, test)
    bench = pd.read_csv(folder/"benchmark.csv")
    ref = pd.MultiIndex.from_tuples([(g, m, v) for g in GEOMETRIES for m, v in MODELS], names=MODEL)
    same_index(bench, MODEL, ref, "benchmark.csv")
    require(((bench.nTrain == 384) & (bench.selection == 1) &
             (bench.seed == np.where(bench.method.isin(NEURAL), 42, 0))).all(),
            "Benchmark must use N=384 and 42 or 0")
    check_break_even(bench)
    for name, table in [("summary", overview_table), ("thresholds", thresholds), ("selected", picks),
                        ("subgroups", details), ("contrasts", contrasts), ("geometry_effects", geom)]:
        table.to_csv(folder/(name+".csv"), index=False, float_format="%.12g")
    return overview_table, thresholds, picks, details, contrasts, geom, mesh, bench, flags

