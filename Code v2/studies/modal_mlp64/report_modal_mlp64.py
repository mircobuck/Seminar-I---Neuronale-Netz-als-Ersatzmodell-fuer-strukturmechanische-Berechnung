"""Verify the stored frequency errors and plot the modal MLP study."""

import argparse
from pathlib import Path

import h5py
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd


def verify_errors(csv, mat, runs, role):
    observations = pd.read_csv(csv)
    assert not observations.duplicated(["Id", "CaseId", "Rank"]).any()
    with h5py.File(mat) as data:
        ref = pd.DataFrame(data["D/frequencyHz"][()].T, index=data["D/id"][()].ravel(),
                           columns=range(1, 7))
    assert len(observations) == len(runs)*ref.size and set(observations.Id) == set(runs.index)
    expected = ref.stack().reindex(pd.MultiIndex.from_frame(observations[["CaseId", "Rank"]]))
    np.testing.assert_allclose(observations.FemHz, expected, rtol=2e-13)
    errors = 100 * (observations.MlpHz - observations.FemHz).abs() / observations.FemHz
    np.testing.assert_allclose(observations.ErrorPct, errors, atol=1e-10)
    for run_id, values in errors.groupby(observations.Id):
        assert len(values) == ref.size
        ordered = np.sort(values)
        p95 = ordered[int(np.ceil(0.95 * len(ordered))) - 1]
        np.testing.assert_allclose(
            runs.loc[run_id, [role+"MedianPct", role+"P95Pct"]].to_numpy(dtype=float),
            [np.median(ordered), p95], atol=1e-10,
        )


def verify(out, configs, fit_source, val_file, width=64):
    runs = pd.read_csv(out / "run_results.csv").set_index("Id", verify_integrity=True)
    expected_depths = 6 if width == 128 or (out / "depth_study_source.txt").exists() else 5
    assert set(configs.Depth) == set(range(1,expected_depths+1))
    assert len(configs) == 6*expected_depths and len(runs) == 3*len(configs)
    data_dir = Path(__file__).resolve().parents[2] / "data_generation" / "data" / "modal"
    verify_errors(out / "test_frequencies.csv", data_dir / "test.mat", runs, "Test")
    if fit_source != out or width == 128:
        verify_errors(out / "validation_frequencies.csv", val_file, runs, "Val")
    with h5py.File(data_dir / "train.mat") as data:
        train_times = pd.Series(data["D/seconds"][()].ravel(), index=data["D/id"][()].ravel())
    subsets = {}
    for r in runs.reset_index().itertuples():
        folder = out if r.Depth == 6 else fit_source
        with h5py.File(folder / "fits" / r.Id / "result.mat") as checkpoint:
            ids = tuple(checkpoint["result/trainingIds"][()].ravel())
            config = checkpoint["result/config"]
            assert (config["hiddenWidth"][()].item(), config["hiddenLayers"][()].item(),
                    config["seed"][()].item()) == (width, r.Depth, r.Seed)
        assert len(set(ids)) == r.N and ids == subsets.setdefault(r.N, ids)
        np.testing.assert_allclose(train_times.loc[list(ids)].sum(), r.HistoricalTrainFemSec)
    for small, large in zip(sorted(subsets), sorted(subsets)[1:]):
        assert set(subsets[small]).issubset(subsets[large])
    grouped = runs.groupby(["N", "Depth"])
    assert (grouped.size() == 3).all()
    for metric in ["ValMedianPct", "ValP95Pct", "TestMedianPct", "TestP95Pct"]:
        np.testing.assert_allclose(configs[f"mean_{metric}"], grouped[metric].mean().values)
    savings = configs.FemMeanSingleSec - configs.MlpMeanSingleSec
    offline = configs.EstimatedTrainFemSec + configs.FitSecSeed42 + configs.LoadSecSeed42
    np.testing.assert_equal(configs.BreakEvenPairedDataFitLoad.values, np.ceil(offline / savings).values)
    assert configs.SelectedOverall.sum() == 1 and configs.SelectedAtN.sum() == 6
    ordered = configs.sort_values(["mean_ValP95Pct","mean_ValMedianPct","N","Depth"])
    assert ordered.SelectedOverall.iloc[0] and ordered.drop_duplicates("N").SelectedAtN.all()
    return runs, subsets


def correct_fem_times(out, configs, subsets):
    history = pd.read_csv(out / "training_fem_times.csv").set_index("CaseId", verify_integrity=True)
    assert set(history.index) == set(subsets[max(subsets)])
    intervals = pd.read_csv(Path(__file__).with_name("fem_sleep_intervals.csv"),
                            parse_dates=["OldTimeUtc", "NewTimeUtc", "CaseFileWriteUtc"])
    intervals = intervals.sort_values("OldTimeUtc")
    assert intervals.ClockRecord1.is_unique
    assert (intervals.OldTimeUtc.iloc[1:].array >= intervals.NewTimeUtc.iloc[:-1].array).all()
    intervals["SleepSec"] = (intervals.NewTimeUtc - intervals.OldTimeUtc).dt.total_seconds()
    case_time = pd.to_timedelta(intervals.CaseId.map(history.HistoricalFemSec), unit="s")
    assert (intervals.OldTimeUtc >= intervals.CaseFileWriteUtc - case_time).all()
    assert (intervals.NewTimeUtc <= intervals.CaseFileWriteUtc).all() and (intervals.SleepSec > 0).all()
    history["SleepSec"] = intervals.groupby("CaseId").SleepSec.sum().reindex(history.index, fill_value=0)
    history["AwakeFemSec"] = history.HistoricalFemSec - history.SleepSec
    assert (history.AwakeFemSec > 0).all()
    history.to_csv(out / "fem_zeitkorrektur.csv")

    for n, ids in subsets.items():
        subset = history.loc[list(ids)]
        np.testing.assert_allclose(configs.loc[configs.N == n, "HistoricalTrainFemSec"],
                                   subset.HistoricalFemSec.sum())
        configs.loc[configs.N == n, "TrainFemSleepSec"] = subset.SleepSec.sum()
        configs.loc[configs.N == n, "AwakeTrainFemSec"] = subset.AwakeFemSec.sum()
    offline = configs.AwakeTrainFemSec + configs.FitSecSeed42 + configs.LoadSecSeed42
    configs["BreakEvenPairedAwakeDataFitLoad"] = np.ceil(
        offline / (configs.FemMeanSingleSec - configs.MlpMeanSingleSec)
    ).astype(int)
    return history


def plot_errors(out, configs, width=64):
    fig, axes = plt.subplots(1, 2, figsize=(10, 4.8), layout="constrained")
    colors = ["#283b7d", "#007566", "#cf7028", "#935096", "#826429", "#b92b54"]
    for ax, metric, title in zip(axes, ["Median", "P95"], ["Medianfehler", "95. Perzentil"]):
        for color, (depth, group) in zip(colors, configs.groupby("Depth")):
            ax.plot(group.N, group[f"mean_Test{metric}Pct"], marker="o", ms=4, color=color,
                    label=f"{depth} Schicht" if depth == 1 else f"{depth} Schichten")
        ax.set_xscale("log", base=2)
        ax.set_xticks(sorted(configs.N.unique()), labels=sorted(configs.N.unique()))
        ax.set(xlabel="FEM-Trainingsfälle", ylabel="Relativer Frequenzfehler (%)", title=title)
        ax.set_ylim(bottom=0)
        ax.grid(axis="y", alpha=0.25)
    axes[0].legend(frameon=False, fontsize=9)
    fig.suptitle(f"Sechs Eigenfrequenzen · Testfehler bei {width} Neuronen je Schicht", fontsize=13)
    fig.savefig(out / "lernkurven.png", dpi=180)
    plt.close(fig)


def plot_timing(out, configs, width=64):
    selected = configs.loc[configs.SelectedAtN.astype(bool)].sort_values("N")
    fem = selected.FemMeanSingleSec.iloc[0]
    q = np.arange(0, int(np.ceil(1.25 * selected.BreakEvenPairedAwakeDataFitLoad.max())) + 1)
    fig, ax = plt.subplots(figsize=(8, 5), layout="constrained")
    ax.plot(q, q * fem / 60, color="#17273c", lw=2.3, label="FEM, serielle Einzelanfragen")
    for color, r in zip(plt.colormaps["viridis"](np.linspace(0.08, 0.83, len(selected))),
                        selected.itertuples()):
        initial = r.AwakeTrainFemSec + r.FitSecSeed42 + r.LoadSecSeed42
        ax.plot(q, (initial + q * r.MlpMeanSingleSec) / 60, color=color,
                label=f"MLP · {r.N} Trainingsfälle · Tiefe {r.Depth}")
        ax.scatter(r.BreakEvenPairedAwakeDataFitLoad, r.BreakEvenPairedAwakeDataFitLoad * fem / 60,
                   color=color, s=22, zorder=4)
    ax.set(xlabel="Neue Balkenfälle", ylabel="Kumulierte Rechenzeit (min)",
           title=f"FEM und MLP mit {width} Neuronen je Schicht")
    ax.set_xlim(left=0, right=q[-1])
    ax.set_ylim(bottom=0)
    ax.grid(axis="y", alpha=0.2)
    ax.legend(loc="upper left", bbox_to_anchor=(1, 1), frameon=False, fontsize=8)
    fig.savefig(out / "amortisation.png", dpi=180)
    plt.close(fig)


def plot_depth_errors(out, configs, runs, width=64):
    fig, axes = plt.subplots(2, 3, figsize=(11, 6.7), sharex=True, sharey=True)
    fig.subplots_adjust(left=.095, right=.985, top=.78, bottom=.13, wspace=.16, hspace=.36)
    fig.text(.095, .955, "Wie verändert die Netztiefe den Frequenzfehler?",
             fontsize=18, weight="bold", color="#163047")
    fig.text(.095, .91, f"64 Testbalken · sechs Eigenfrequenzen · {width} Neuronen je versteckter Schicht",
             fontsize=10.5, color="#475569")
    for ax, (n, group) in zip(axes.flat, configs.groupby("N")):
        group = group.sort_values("Depth")
        seed_runs = runs.loc[runs.N == n].groupby("Depth")
        for metric, color, marker in [("Median", "#007677", "o"), ("P95", "#ab4e19", "s")]:
            values = seed_runs[f"Test{metric}Pct"]
            bounds = values.agg(["min", "max"]).reindex(group.Depth)
            ax.fill_between(group.Depth, bounds["min"], bounds["max"], color=color, alpha=.13, lw=0)
            ax.plot(group.Depth, group[f"mean_Test{metric}Pct"], color=color, marker=marker,
                    ms=4.5, lw=2, label=metric)
        ax.set_title(f"{n} Trainingsfälle", loc="left", fontsize=12, weight="bold")
        ax.set_yscale("log")
        ax.set_yticks([1, 2, 5, 10, 20, 50], labels=["1", "2", "5", "10", "20", "50"])
        ax.set_ylim(min(.75, .95*runs.TestMedianPct.min()), max(65,1.05*runs.TestP95Pct.max()))
        ax.minorticks_off()
        ax.set_xticks(group.Depth)
        ax.set_xlim(.8, configs.Depth.max()+.2)
        ax.grid(axis="y", alpha=.22)
        ax.spines[["top", "right"]].set_visible(False)
    fig.legend(*axes.flat[0].get_legend_handles_labels(), loc="center left",
               bbox_to_anchor=(.088, .853), ncol=2, frameon=False, handlelength=2)
    fig.text(.36, .853, "Linien: Mittel über drei Seeds   ·   Bänder: Minimum bis Maximum",
             fontsize=9.5, color="#475569", va="center")
    fig.supylabel("Relativer Testfehler (%) · logarithmische Skala", x=.023, fontsize=11, y=.46)
    fig.supxlabel("Anzahl versteckter Schichten", y=.055, fontsize=11)
    fig.savefig(out / "fehler_nach_netztiefe.png", dpi=180)
    fig.savefig(out / "fehler_nach_netztiefe.pdf")
    plt.close(fig)


def plot_depth_times(out, configs, width=64):
    fig, axes = plt.subplots(1, 2, figsize=(10.5, 5.7))
    fig.subplots_adjust(left=.10, right=.98, bottom=.19, top=.73, wspace=.24)
    fig.text(.065, .945, f"Rechenzeit für alle {len(configs)} MLP-Konfigurationen",
             fontsize=18, weight="bold", color="#163047")
    fig.text(.065, .89, f"{width} Neuronen je Schicht · Jede Zelle zeigt eine Kombination aus Trainingsumfang und Netztiefe.",
             color="#475569", fontsize=10.5)
    for ax, col, factor, title, caption in zip(
        axes, ["median_FitSec", "MlpMeanSingleSec"], [1, 1000],
        ["Trainingszeit (s)", "Vorhersage pro Balken (ms)"],
        ["Median der drei Trainingsläufe", "Seed 42 · Mittel der zwölf Fallmediane"],
    ):
        times = configs.pivot(index="N", columns="Depth", values=col) * factor
        values = times.to_numpy()
        colors = ax.imshow(values, cmap="Blues", vmin=0, aspect="auto")
        for (i, j), value in np.ndenumerate(values):
            ax.text(j, i, f"{value:.2f}".replace(".", ","), ha="center", va="center",
                    color="white" if colors.norm(value) >= .64 else "#132f48", fontsize=11)
        ax.set_xticks(range(len(times.columns)), labels=times.columns)
        ax.set_yticks(range(len(times)), labels=times.index)
        ax.set_xlabel("Versteckte Schichten", labelpad=8)
        ax.set_title(title, fontsize=13, loc="left", weight="bold", pad=10)
        ax.tick_params(length=0, pad=6)
        ax.spines[:].set_visible(False)
        ax.text(0, -.20, caption, transform=ax.transAxes, fontsize=9.5, color="#475569")
    axes[0].set_ylabel("FEM-Trainingsfälle", labelpad=8)
    fig.savefig(out / "zeiten_nach_netztiefe.png", dpi=180)
    fig.savefig(out / "zeiten_nach_netztiefe.pdf")
    plt.close(fig)


def plot_time_panels(out, configs, width=64):
    results = configs.loc[:, ["N", "Depth", "MlpMeanSingleSec", "FitSecSeed42",
                              "LoadSecSeed42", "HistoricalTrainFemSec", "TrainFemSleepSec",
                              "AwakeTrainFemSec", "BreakEvenPairedAwakeDataFitLoad"]].copy()
    results["TotalToFirstPredictionSec"] = results[
        ["HistoricalTrainFemSec", "FitSecSeed42", "LoadSecSeed42", "MlpMeanSingleSec"]
    ].sum(axis=1, skipna=False)
    results["AwakeTotalToFirstPredictionSec"] = results[
        ["AwakeTrainFemSec", "FitSecSeed42", "LoadSecSeed42", "MlpMeanSingleSec"]
    ].sum(axis=1, skipna=False)
    assert results.HistoricalTrainFemSec.nunique() == len(results.N.unique())
    assert (results.groupby("N").HistoricalTrainFemSec.nunique() == 1).all()
    assert np.isfinite(results.TotalToFirstPredictionSec).all()
    results.to_csv(out / "zeitprofile.csv", index=False)
    series = [
        ("MlpMeanSingleSec", "Einzelvorhersage", "#007677", "o"),
        ("FitSecSeed42", "MLP-Training", "#ad501d", "s"),
        ("AwakeTotalToFirstPredictionSec", "Gesamt bis zur ersten Vorhersage", "#413789", "D"),
    ]

    def duration(seconds):
        if seconds < 1:
            value, unit = seconds * 1000, "ms"
        elif seconds < 60:
            value, unit = seconds, "s"
        elif seconds < 3600:
            value, unit = seconds / 60, "min"
        else:
            value, unit = seconds / 3600, "h"
        return f"{value:.2f} {unit}".replace(".", ",")

    def draw(ax, group, label_values):
        for col, label, color, marker in series:
            ax.plot(group.Depth, group[col], label=label, color=color, marker=marker, lw=2, ms=4.5)
            if label_values:
                for depth, seconds in zip(group.Depth, group[col]):
                    ax.annotate(duration(seconds), (depth, seconds), xytext=(0, 7),
                                textcoords="offset points", ha="center", color=color, fontsize=9)
        ax.set_yscale("log")
        ax.set_ylim(.003, 18000)
        ax.set_yticks([.01, .1, 1, 10, 60, 600, 3600],
                      labels=["10 ms", "0,1 s", "1 s", "10 s", "1 min", "10 min", "1 h"])
        ax.set_xticks(group.Depth)
        ax.set_xlim(.7, configs.Depth.max()+.3)
        ax.minorticks_off()
        ax.grid(axis="y", alpha=.2)
        ax.spines[["top", "right"]].set_visible(False)

    fig, axes = plt.subplots(2, 3, figsize=(11.6, 8), sharex=True, sharey=True)
    fig.subplots_adjust(left=.085, right=.985, top=.79, bottom=.125, wspace=.14, hspace=.36)
    title = f"Zeit bis zur ersten Vorhersage · {width} Neuronen je Schicht"
    fig.text(.085, .95, title, fontsize=17, weight="bold", color="#163047")
    formula = "Gesamt = FEM-Zeit ohne Ruhephasen + MLP-Training + einmaliges Laden + eine Vorhersage"
    fig.text(.085, .91, formula, fontsize=10, color="#475569")
    single_dir = out / "zeitplots"
    single_dir.mkdir(exist_ok=True)
    for ax, (n, group) in zip(axes.flat, results.groupby("N")):
        group = group.sort_values("Depth")
        fem_note = f"FEM-Daten · {duration(group.AwakeTrainFemSec.iloc[0])}"
        draw(ax, group, False)
        ax.set_title(f"{n} Trainingsfälle", loc="left", fontsize=12, weight="bold", pad=6)
        ax.text(.99, 1.025, fem_note, transform=ax.transAxes, ha="right", va="bottom",
                fontsize=8.5, color="#526173")
        one, detail = plt.subplots(figsize=(8, 5.7))
        one.subplots_adjust(left=.12, right=.97, top=.77, bottom=.14)
        draw(detail, group, True)
        detail.set(xlabel="Anzahl versteckter Schichten", ylabel="Zeit (logarithmische Skala)")
        one.text(.12, .94, f"{n} Trainingsfälle · sechs Eigenfrequenzen",
                 fontsize=17, weight="bold", color="#163047")
        one.text(.12, .885, f"{fem_note}   |   {width} Neuronen je Schicht   |   Seed 42",
                 fontsize=10, color="#475569")
        detail.legend(loc="lower left", bbox_to_anchor=(-.015, 1.01), ncol=3, fontsize=9, frameon=False)
        one.text(.12, .025, formula, fontsize=8.5, color="#475569")
        one.savefig(single_dir / f"zeitprofil_{n:03d}.png", dpi=180)
        plt.close(one)
    fig.legend(*axes.flat[0].get_legend_handles_labels(), loc="center left",
               bbox_to_anchor=(.077, .86), ncol=3, frameon=False)
    fig.supxlabel("Anzahl versteckter Schichten", y=.07, fontsize=11)
    fig.text(.085, .025, "Logarithmische Zeitachse · Seed 42 · Mittel der Fallmediane für Einzelvorhersagen",
             fontsize=9, color="#475569")
    fig.savefig(out / "zeitprofile.png", dpi=180)
    fig.savefig(out / "zeitprofile.pdf")
    plt.close(fig)


def write_report(out, configs, runs, history, fit_source, val_file, validation_study, paired_study=None):
    def de(value, digits=2):
        return f"{value:.{digits}f}".replace(".", ",")

    by_n = configs.loc[configs.SelectedAtN.astype(bool)].sort_values("N")
    best = configs.loc[configs.SelectedOverall.astype(bool)].iloc[0]
    same = runs.loc[(runs.N == best.N) & (runs.Depth == best.Depth)]
    measured = same.loc[same.Seed == 42].iloc[0]
    affected = history.loc[history.SleepSec > 0]
    with h5py.File(val_file) as data:
        seconds = data["D/seconds"][()].ravel()
        nval = len(seconds)
        validation_seconds = seconds.sum()
        assert not set(affected.index).intersection(data["D/id"][()].ravel())
    search_and_data = history.AwakeFemSec.sum() + validation_seconds + runs.FitSec.sum() + best.LoadSecSeed42
    with_selection = int(np.ceil(search_and_data / (best.FemMeanSingleSec - best.MlpMeanSingleSec)))
    report = [
        "# Sechs Eigenfrequenzen mit einem direkten MLP",
        "",
        f"Die Validierung wählte {int(best.N)} Trainingsfälle und {int(best.Depth)} versteckte "
        f"Schichten mit je {128 if paired_study else 64} Neuronen. Auf 64 bekannten Testbalken betrugen der Medianfehler "
        f"{de(best.mean_TestMedianPct)} % und P95 {de(best.mean_TestP95Pct)} % "
        "(Mittel der drei Einzelnetz-Kennzahlen).",
        "",
        "## Ergebnisse nach Trainingsumfang",
        "",
        "Die Tabelle zeigt je Trainingsgröße die auf der Validierung ausgewählte Tiefe. "
        "Fehler beziehen sich auf den Testsplit. Zeiten und Amortisation beziehen sich auf das "
        "einzelne Netz mit Seed 42. Jede Anfrage liefert sechs Frequenzen.",
        "",
        "| Trainingsfälle | Tiefe | Median (%) | P95 (%) | Fit (s) | Einzelfall (ms) | "
        "Amortisation bei vorhandenen Daten | Amortisation inkl. FEM-Erzeugung ohne Ruhephasen |",
        "|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for r in by_n.itertuples():
        report.append(f"| {r.N} | {r.Depth} | {de(r.mean_TestMedianPct)} | {de(r.mean_TestP95Pct)} "
                      f"| {de(r.FitSecSeed42)} | {de(r.MlpMeanSingleSec*1000)} "
                      f"| {r.BreakEvenPairedFitLoad} | {r.BreakEvenPairedAwakeDataFitLoad} |")
    report += [
        "",
        "![Lernkurven für alle Netztiefen](lernkurven.png)",
        "",
        "![Median und P95 nach Netztiefe für jede Trainingsgröße](fehler_nach_netztiefe.png)",
        "",
        "## Modellwahl und Fehlermessung",
        "",
        f"6 Trainingsgrößen × {configs.Depth.nunique()} Tiefen × 3 Initialisierungen (42/43/44) ergeben {len(runs)} Fits. "
        "Alle Tiefen und Seeds erhalten dieselbe Teilmenge je Größe. Die Teilmengen sind "
        "verschachtelt (Auswahlseed 20261112). Adam, 200 Epochen, Lernrate 0,001, "
        "Batchgröße min(32, N), Tanh und standardisierte Ausgabe-MSE auf der CPU. "
        "Normalisierung und Gewichte wurden je Fit nur aus den Trainingsfällen gelernt.",
        "",
        "Die Rangfolge ergibt sich aus der Validierung. Maßgeblich ist das über "
        "drei Seeds gemittelte Validierungs-P95, danach der Validierungsmedian. Bei Gleichstand "
        f"folgen geringere Trainingsgröße und Tiefe. Die Validierung umfasst {nval} Balken. "
        "Der Test verwendet dieselben 64 Testbalken wie die frühere Modalstudie. "
        "Das begrenzt die Aussage über neue Geometrien und über die Stabilität der Auswahl.",
        "",
        "Für jeden Balken und jeden der sechs nach Frequenz sortierten Ränge wird "
        "100 × |MLP − FEM| / FEM berechnet. Median und Nearest-Rank-P95 beziehen sich "
        f"je Modell auf {6*nval} Validierungs- bzw. 384 Testwerte. Die Tabelle mittelt die "
        "Kennzahlen der drei Netze. Für das zeitlich vermessene Netz der ausgewählten "
        f"Gesamtkonfiguration sind es einzeln {de(measured.TestMedianPct)} % und "
        f"{de(measured.TestP95Pct)} %. Das Test-P95 der drei Seeds liegt zwischen "
        f"{de(same.TestP95Pct.min())} % und {de(same.TestP95Pct.max())} %.",
        "",
        "## FEM-Zeiten und Amortisation",
        "",
        "Die Studie verwendet vorhandene FEM-Trainingsdaten. Der serielle FEM-Benchmark "
        "vom 24. November 2026 umfasst zwölf feste Balken mit je zwei Wiederholungen. "
        "Die MLP-Messung umfasst dieselben zwölf Balken, einen Warm-up je Aufrufart, "
        "30 Wiederholungen pro Einzelfall und 30 gemeinsame 12er-Aufrufe je Seed-42-Modell. "
        f"Die FEM benötigt im Mittel der zwölf Fallmediane {de(best.FemMeanSingleSec)} s "
        f"und im Median {de(best.FemSingleSec)} s. Die Hardware- und Systemlast zu beiden "
        "Zeitpunkten kann sich unterscheiden. Der neue Lauf verwendete MATLAB R2025b "
        "Update 1 auf einem AMD Ryzen 5 4500U. Der erste Fit (N=12, Tiefe 1, Seed 42) "
        "enthält Startaufwand. Die Konfigurationstabelle enthält zusätzlich die mediane "
        "Fit-Zeit über die drei Seeds.",
        "",
        "Die Tabelle berechnet auf ganze neue Einzelanfragen aufgerundet "
        "(Datenkosten + Fit + einmaliges Laden) / (mittlere FEM-Zeit − mittlere MLP-Zeit). "
        "Beide Mittel verwenden dieselben zwölf Fallmediane. Bei vorhandenen Daten gilt "
        "Datenkosten = 0. Die rechte Spalte summiert für die tatsächlich genutzten Trainingsfälle "
        "die frühere FEM-Dauer abzüglich der protokollierten Ruhephasen. Die Schwellen gelten "
        "für eine vorgegebene Architektur. Der komplette "
        f"Vergleich der {len(runs)} Fits benötigte aufsummiert {de(runs.FitSec.sum()/60,1)} min reine "
        "Fit-Zeit. Entwicklungs-, Validierungs- und Testkosten sind separat zu betrachten.",
        "",
        f"Für den gesamten Architekturvergleich fallen einmalig die bereinigten Erzeugungszeiten "
        f"der 384 Trainingsfälle, {de(validation_seconds/60)} min für die {nval} Validierungsfälle, "
        f"die Fit-Zeit aller {len(runs)} Modelle und ein Ladevorgang an. Diese Kosten amortisieren sich "
        f"bei gleicher Fallmischung wie im Benchmark ab {with_selection} neuen Einzelanfragen. "
        f"Testdaten, Messwiederholungen, Softwareentwicklung und Auswertungsaufwand liegen "
        f"außerhalb dieser Rechnung.",
        "",
        f"Die 384 historischen FEM-Zeiten summieren sich auf {de(history.HistoricalFemSec.sum()/3600)} h. "
        f"Windows protokollierte während {len(affected)} dieser Rechnungen sieben Ruhephasen "
        f"mit insgesamt {de(history.SleepSec.sum()/3600)} h. Nach Abzug dieser Unterbrechungen "
        f"bleiben {de(history.AwakeFemSec.sum()/60)} min für 384 Fälle. Gemessen wird die "
        "verstrichene Zeit im Wachzustand einschließlich möglicher Aufwach- und Systemlast.",
        "",
        "| Trainingsfall | Protokollierte Dauer (min) | Ruhephasen (min) | Verbleibende Zeit (s) |",
        "|---:|---:|---:|---:|",
        *[f"| {r.Index} | {de(r.HistoricalFemSec/60)} | {de(r.SleepSec/60)} | {de(r.AwakeFemSec)} |"
          for r in affected.itertuples()],
        "",
        "Die Windows-Systemereignisse Kernel-Power 42 und 107 dokumentieren Einschlafen und "
        "Aufwachen. Die Differenz von NewTime und OldTime im anschließenden Kernel-General-Ereignis 1 "
        "liefert die jeweilige Zeitkorrektur. Die UTC-Zeiten liegen innerhalb des zugeordneten "
        "Fallzeitfensters, geprüft anhand der gespeicherten FEM-Dauer und des Schreibzeitpunkts "
        "der Falldatei. Alle Fälle gehen mit ihrer verbleibenden Dauer ein. "
        "[Sieben Ereignisintervalle mit Zeitstempeln und Protokollnummern](../../studies/modal_mlp64/fem_sleep_intervals.csv) · "
        "[Zeitkorrektur für alle 384 Fälle](fem_zeitkorrektur.csv)",
        "",
        "![Amortisation einschließlich FEM-Datenerzeugung ohne Ruhephasen](amortisation.png)",
        "",
        "![Trainings- und Vorhersagezeit aller Netzeinstellungen](zeiten_nach_netztiefe.png)",
        "",
        "Die sechs Zeitprofile verwenden die FEM-Zeit der jeweiligen Trainingsfälle nach "
        "Abzug der protokollierten Ruhephasen. Die Gesamtzeit addiert diese Dauer, den gemessenen Fit "
        "mit Seed 42, einmaliges Modellladen und eine Einzelvorhersage. Sie setzt sich aus "
        "Messungen verschiedener Läufe zusammen. Die Trainingsdaten lagen für die aktuelle "
        "Studie bereits vor. In zeitprofile.csv enthält AwakeTotalToFirstPredictionSec die "
        "gezeichnete Gesamtzeit und TotalToFirstPredictionSec die historische Summe einschließlich Ruhephasen.",
        "",
        "![Einzelvorhersage, MLP-Training und Gesamtzeit je Trainingsgröße](zeitprofile.png)",
        "",
        "[Sechs Einzelgrafiken](zeitplots/) · [Messwerte und Summen in Sekunden](zeitprofile.csv)",
        "",
        "## Datentabellen",
        "",
        f"- [Alle {len(configs)} Konfigurationen, einschließlich Batchzeiten](configuration_summary.csv)",
        f"- [{len(runs)} Einzelläufe mit Validierungs- und Testfehlern](run_results.csv)",
        "- [Einzelne FEM- und MLP-Frequenzen in Hz](test_frequencies.csv)",
        "- [Modellauswahl anhand der Validierung](validation_selection.csv)",
        "- [Historische FEM-Zeiten je Trainingsfall](training_fem_times.csv)",
        "",
        "Die Spalten mit „Paired“ verwenden den Mittelwert über die zwölf Fallmediane. "
        "Die weiteren Einzelfall-Szenarien verwenden wie die Novemberstudie den Median "
        "über Fallmediane und zählen den Fit ohne Ladevorgang. Die Spalte für Batches zählt "
        "neue Balkenfälle in Gruppen von zwölf. Modelle, Fit-Protokolle, Trainings-IDs und "
        "Rohzeiten der Vorhersagen liegen " + ("unter `fits/`." if fit_source == out else
         f"[im ursprünglichen Studienlauf](../{fit_source.name}/fits/).")
         + (" Die Netze mit sechs versteckten Schichten liegen im [Ergänzungslauf](fits/)." if not paired_study and validation_study != out else ""),
    ]
    if paired_study:
        from compare_modal_widths import compare_widths
        comparison = compare_widths(out, paired_study, configs, runs, history.AwakeFemSec.sum(), validation_seconds)
        start = report.index("## Ergebnisse nach Trainingsumfang")
        report[start:start] = comparison
        report += ["", "## Reproduktion", "", "Im MATLAB-Projektordner `Code v2` wird die 128er-Studie mit diesem Aufruf gestartet.", "",
                   "```matlab", "addpath('studies/modal_mlp64')",
                   f"out = fullfile(pwd,'experiments','{out.name}');",
                   f"study64 = fullfile(pwd,'experiments','{paired_study.name}');", "runModalMlp128(out,study64)", "```",
                   "", "```powershell", f"py -3.12 studies/modal_mlp64/report_modal_mlp64.py experiments/{out.name}", "```"]
    elif validation_study != out:
        deep = configs[configs.Depth.eq(6)]
        five = configs[configs.Depth.eq(5)].set_index("N")
        n_selected = int(deep.SelectedAtN.sum())
        selection_text = (f"Bei {n_selected} von sechs Trainingsgrößen erreicht das neue Netz das niedrigste mittlere Validierungs-P95."
                          if n_selected else "Bei allen sechs Trainingsgrößen erreicht eine Architektur mit weniger Schichten das niedrigste mittlere Validierungs-P95.")
        section = [
            "## Ergänzung um sechs versteckte Schichten", "",
            "Die 18 zusätzlichen MATLAB-Trainingsläufe nutzen pro Trainingsumfang und Seed exakt die Fallreihenfolge "
            "und Einstellungen des zugehörigen Fünf-Schichten-Netzes. Die 90 vorhandenen Ergebnisse wurden übernommen. "
            "Validierung und Test umfassen je 64 getrennte Balken mit je sechs Frequenzen. Die FEM-Referenzen lagen bereits vor.",
            "", f"{selection_text} "
            f"Die 18 neuen Fits benötigten zusammen {de(runs.loc[runs.Depth.eq(6),'FitSec'].sum()/60)} min. "
            "Die Zeit des ersten neuen Fits enthält Anlaufaufwand der MATLAB-Sitzung.", "",
            "| Trainingsfälle | Validierungs-P95 bei 5 Schichten (%) | Validierungs-P95 bei 6 Schichten (%) | Testmedian bei 6 (%) | Test-P95 bei 6 (%) | Fit Seed 42 (s) | Einzelvorhersage (ms) |",
            "|---:|---:|---:|---:|---:|---:|---:|",
            *[f"| {r.N} | {de(five.loc[r.N,'mean_ValP95Pct'])} | {de(r.mean_ValP95Pct)} | {de(r.mean_TestMedianPct)} | {de(r.mean_TestP95Pct)} | {de(r.FitSecSeed42)} | {de(r.MlpMeanSingleSec*1000)} |" for r in deep.itertuples()],
            "", f"[Bisherige Studie mit fünf Netztiefen](../{validation_study.name}/REPORT.md) · "
            "[Alle Validierungsvorhersagen](validation_frequencies.csv)", "",
        ]
        start = report.index("## Ergebnisse nach Trainingsumfang")
        report[start:start] = section
        report += ["", "## Reproduktion", "", "Der folgende Aufruf startet die Ergänzungsstudie im MATLAB-Projektordner `Code v2`.", "",
            "```matlab", "addpath('studies/modal_mlp64')",
            f"out = fullfile(pwd,'experiments','{out.name}');",
            f"base = fullfile(pwd,'experiments','{validation_study.name}');", "addModalMlp64Depth6(out,base)", "```",
            "", "```powershell", f"py -3.12 studies/modal_mlp64/report_modal_mlp64.py experiments/{out.name}", "```"]
    elif fit_source != out:
        previous = pd.read_csv(fit_source / "configuration_summary.csv")
        prev_by_n = previous.loc[previous.SelectedAtN.astype(bool)].set_index("N")
        section = [
            "## Erweiterung von 12 auf 64 Validierungsbalken", "",
            f"Die ursprünglichen zwölf Fälle und 52 neue FEM-Rechnungen ergeben 64 getrennte Validierungsbalken. "
            f"Die 52 neuen Referenzen benötigten zusammen {de(seconds[12:].sum()/60)} min reine FEM-Laufzeit. "
            "Die sechs Eingabeparameter wurden für die Ergänzung jeweils in 52 gleich große Intervalle unterteilt "
            "und per Latin Hypercube kombiniert (Seed 20261206). Geometrie, Materialbereiche und FEM-Auflösung "
            "entsprechen der ursprünglichen Studie. Fall-IDs und Eingabeparameter sind von Training und Test getrennt.",
            "",
            "Alle 90 gespeicherten Netze wurden unverändert auf den 64 Fällen ausgewertet. Für jedes einzelne Netz "
            "gelten weiterhin die früheren Testfehler und Zeitmessungen. Die folgenden Testwerte im Bericht gehören "
            "jeweils zur neu gewählten Architektur. Die Ergebnisse der 64 Testbalken waren aus der ersten Auswertung bekannt.",
            "",
            "| Trainingsfälle | Tiefe bei 12 Validierungsfällen | Tiefe bei 64 Validierungsfällen | Validierungsmedian (%) bei 64 | Validierungs-P95 (%) bei 64 |",
            "|---:|---:|---:|---:|---:|",
            *[f"| {r.N} | {int(prev_by_n.loc[r.N, 'Depth'])} | {r.Depth} | {de(r.mean_ValMedianPct)} | {de(r.mean_ValP95Pct)} |" for r in by_n.itertuples()],
            "", "[64 FEM-Referenzen](validation_reference/val.mat) · [Fallparameter](validation_reference/design.csv) · "
            "[Vorhersagen und Validierungsfehler aller 90 Netze](validation_frequencies.csv)", "",
        ]
        start = report.index("## Ergebnisse nach Trainingsumfang")
        report[start:start] = section
        report += [
            "", "## Reproduktion", "",
            "Im MATLAB-Projektordner `Code v2` erzeugt der folgende Aufruf fehlende FEM-Referenzen "
            "und bewertet die gespeicherten Netze erneut. Vorhandene FEM-Fälle werden anhand ihrer Prüfsummen geladen.",
            "", "```matlab", "addpath('studies/modal_mlp64')",
            f"out = fullfile(pwd,'experiments','{out.name}');",
            f"original = fullfile(pwd,'experiments','{fit_source.name}');",
            "runModalMlp64(out,original)", "```", "",
            "Bericht und Diagramme werden anschließend im selben Projektordner erzeugt.", "",
            "```powershell", f"py -3.12 studies/modal_mlp64/report_modal_mlp64.py experiments/{out.name}", "```",
        ]
    (out / "REPORT.md").write_text("\n".join(report) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    out = parser.parse_args().out.resolve()
    width_marker = out / "width_study_source.txt"
    paired_study = (out / width_marker.read_text().strip()).resolve() if width_marker.exists() else None
    width = 128 if paired_study else 64
    extension_root = paired_study or out
    extension = extension_root / "depth_study_source.txt"
    validation_study = (extension_root / extension.read_text().strip()).resolve() if extension.exists() else out
    origin = validation_study / "fit_source.txt"
    fit_source = (validation_study / origin.read_text().strip()).resolve() if origin.exists() and not paired_study else out
    val_file = (validation_study / "validation_reference/val.mat" if origin.exists() else
                Path(__file__).resolve().parents[2] / "data_generation/data/modal/val.mat")
    configs = pd.read_csv(out / "configuration_summary.csv").sort_values(["N", "Depth"])
    runs, subsets = verify(out, configs, fit_source, val_file, width)
    history = correct_fem_times(out, configs, subsets)
    plot_errors(out, configs, width)
    plot_timing(out, configs, width)
    plot_depth_errors(out, configs, runs, width)
    plot_depth_times(out, configs, width)
    plot_time_panels(out, configs, width)
    write_report(out, configs, runs, history, fit_source, val_file, validation_study, paired_study)
    print(f"Verified {len(runs)} models, {len(configs)} configurations and the reported frequency errors.")
