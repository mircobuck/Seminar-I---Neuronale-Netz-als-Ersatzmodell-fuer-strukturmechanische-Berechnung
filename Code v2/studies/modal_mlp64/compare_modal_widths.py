"""Pair the two modal MLP width studies on their saved FEM cases."""

import h5py
import numpy as np
import pandas as pd


def compare_widths(out, study64, configs128, runs128, train_seconds, val_seconds):
    def de(value):
        return f"{value:.2f}".replace(".", ",")

    runs64 = pd.read_csv(study64 / "run_results.csv").set_index("Id", verify_integrity=True)
    keys = ["N", "Depth", "Seed"]
    pd.testing.assert_frame_equal(runs64[keys].sort_index(), runs128[keys].sort_index())
    val_study = (study64 / (study64 / "depth_study_source.txt").read_text().strip()).resolve()
    early = (val_study / (val_study / "fit_source.txt").read_text().strip()).resolve()
    with h5py.File(val_study / "validation_reference/val.mat") as data:
        validation_ids = data["D/id"][()].ravel()
    for row in runs128.reset_index().itertuples():
        old = study64 if row.Depth == 6 else early
        path = f"fits/{row.Id}/result.mat"
        with h5py.File(old / path) as narrow, h5py.File(out / path) as wide:
            np.testing.assert_array_equal(narrow["result/trainingIds"][()], wide["result/trainingIds"][()])
            np.testing.assert_array_equal(wide["result/validationIds"][()].ravel(), validation_ids)
            for key in ["maxEpochs", "learningRate", "miniBatchSize", "seed", "hiddenLayers"]:
                np.testing.assert_array_equal(narrow[f"result/config/{key}"][()], wide[f"result/config/{key}"][()])
    for split in ["test", "validation"]:
        cols = ["Id", "CaseId", "Rank", "FemHz"]
        a = pd.read_csv(study64 / f"{split}_frequencies.csv", usecols=cols).sort_values(cols[:3])
        b = pd.read_csv(out / f"{split}_frequencies.csv", usecols=cols).sort_values(cols[:3])
        pd.testing.assert_frame_equal(a.reset_index(drop=True), b.reset_index(drop=True), rtol=2e-13)

    configs64 = pd.read_csv(study64 / "configuration_summary.csv")
    timings64 = pd.read_csv(study64 / "zeitprofile.csv")
    configs64 = configs64.merge(timings64[["N", "Depth", "AwakeTrainFemSec", "TrainFemSleepSec", "BreakEvenPairedAwakeDataFitLoad",
                                           "AwakeTotalToFirstPredictionSec"]], on=["N", "Depth"], validate="one_to_one")
    timings128 = pd.read_csv(out / "zeitprofile.csv")
    configs128 = configs128.merge(timings128[["N", "Depth", "AwakeTotalToFirstPredictionSec"]],
                                  on=["N", "Depth"], validate="one_to_one")
    narrow = configs64.set_index(["N", "Depth"]).sort_index()
    wide = configs128.set_index(["N", "Depth"]).sort_index()
    pd.testing.assert_index_equal(narrow.index, wide.index)
    for key in ["AwakeTrainFemSec", "FemMeanSingleSec", "FemBatch12Sec"]:
        np.testing.assert_allclose(narrow[key], wide[key], rtol=2e-13)
    all_models = pd.concat([configs64.assign(Width=64), configs128.assign(Width=128)], ignore_index=True)
    assert not all_models.isna().any().any()
    order = ["mean_ValP95Pct", "mean_ValMedianPct", "N", "Depth", "Width"]
    ranking = all_models.sort_values(order)
    winner = ranking.iloc[0]
    all_models["SelectedAcrossWidthsAtN"] = all_models.index.isin(ranking.drop_duplicates("N").index)
    all_models["SelectedAcrossWidthsOverall"] = all_models.index == winner.name
    all_models.sort_values(["N", "Depth", "Width"]).to_csv(out / "breitenvergleich.csv", index=False)
    costs = []
    for scope, chosen, seconds, count in [
        ("64", ranking[ranking.Width.eq(64)].iloc[0], runs64.FitSec.sum(), len(runs64)),
        ("128", ranking[ranking.Width.eq(128)].iloc[0], runs128.FitSec.sum(), len(runs128)),
        ("64+128", winner, runs64.FitSec.sum() + runs128.FitSec.sum(), len(runs64) + len(runs128)),
    ]:
        offline = train_seconds + val_seconds + seconds + chosen.LoadSecSeed42
        savings = chosen.FemMeanSingleSec - chosen.MlpMeanSingleSec
        costs.append(dict(Search=scope, Fits=count, FitSec=seconds, TrainFemSec=train_seconds,
                          ValidationFemSec=val_seconds, LoadSec=chosen.LoadSecSeed42, SavingPerCaseSec=savings,
                          Width=int(chosen.Width), Depth=int(chosen.Depth), N=int(chosen.N),
                          BreakEven=int(np.ceil(offline/savings))))
    pd.DataFrame(costs).to_csv(out / "amortisation_architektursuche.csv", index=False)
    selected = all_models[all_models.SelectedAtN.eq(1)].set_index(["N","Width"])
    section = ["## 64 und 128 Neuronen je versteckter Schicht", "",
               "Beide Breiten wurden mit denselben verschachtelten Trainingsfällen und Seeds verglichen. "
               "Die 108 Netze mit 128 Neuronen wurden neu in MATLAB trainiert. Für Validierung und Test "
               "dienten dieselben getrennten Gruppen von je 64 FEM-Balken wie in der 64er-Studie.", "",
               f"Bei gleicher Tiefe und Trainingsgröße erreicht die 128er-Variante in "
               f"{int((wide.mean_ValP95Pct < narrow.mean_ValP95Pct).sum())} von 36 Paaren das kleinere mittlere Validierungs-P95. "
               f"Die Gesamtwahl fällt auf {int(winner.Width)} Neuronen, {int(winner.Depth)} versteckte Schichten und "
               f"{int(winner.N)} Trainingsfälle. Testmedian und Test-P95 betragen {de(winner.mean_TestMedianPct)} % und "
               f"{de(winner.mean_TestP95Pct)} %.", "",
               "Je Breite und Trainingsgröße zeigt die Tabelle die Tiefe mit dem kleinsten mittleren Validierungs-P95.", "",
               "| Trainingsfälle | Tiefe 64 | Tiefe 128 | Val-P95 64 (%) | Val-P95 128 (%) | Test-P95 64 (%) | Test-P95 128 (%) |",
               "|---:|---:|---:|---:|---:|---:|---:|"]
    for n in sorted(configs128.N.unique()):
        a, b = selected.loc[(n,64)], selected.loc[(n,128)]
        section.append(f"| {n} | {int(a.Depth)} | {int(b.Depth)} | {de(a.mean_ValP95Pct)} | "
                       f"{de(b.mean_ValP95Pct)} | {de(a.mean_TestP95Pct)} | {de(b.mean_TestP95Pct)} |")
    section += ["", "### Amortisation der Architektursuche", "",
                "Pro Szenario zählen die 384 FEM-Trainingsreferenzen und die 64 Validierungsreferenzen jeweils "
                "einmal sowie alle zugehörigen Fits und ein Ladevorgang für das gewählte Netz. Für die spätere "
                "Einzelvorhersage gelten die gemessenen Zeiten des jeweiligen Seed-42-Netzes.", "",
                "| Untersuchte Breite | Trainingsläufe | Summe Fit-Zeiten (min) | Amortisation ab neuen Balken |",
                "|---|---:|---:|---:|"]
    for c in costs:
        section.append(f"| {c['Search']} | {c['Fits']} | {de(c['FitSec']/60)} | {c['BreakEven']} |")
    section += ["", f"[64er-Studie](../{study64.name}/REPORT.md) · [Alle 72 Konfigurationen](breitenvergleich.csv) · "
                "[Kostenkomponenten der drei Vergleiche](amortisation_architektursuche.csv) · "
                "[128er-Validierungsvorhersagen](validation_frequencies.csv)", ""]
    return section
