"""Compare hard routing and shared networks on the stepped-beam holdout."""
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, MaxNLocator
import numpy as np


folder = Path(__file__).resolve().parents[2] / "experiments" / "stepped_beam_experts"
models = ["Baseline", "Shared", "Experts"]
families = ["By", "Bz", "T", "A"]
seeds = [42, 43, 44]


def read_grid(filename, field, keys):
    with (folder / filename).open(encoding="utf-8-sig", newline="") as stream:
        rows = list(csv.DictReader(stream))
    data = {(r["model"], r[field]): r for r in rows}
    if len(data) != len(rows) or set(data) != {(m, str(k)) for m in models for k in keys}:
        raise ValueError(f"Unvollständige oder doppelte Einträge in {filename}")
    return [[data[m, str(k)] for k in keys] for m in models]


def pct(x):
    return f"{x:.3f}".replace(".", ",") + " %"


runs = read_grid("by_run.csv", "seed", seeds)
groups = read_grid("by_family.csv", "family", families)
overall = np.array([[float(r["mapePct"]) for r in row] for row in runs])
errors = np.array([[float(r["mapePct"]) for r in row] for row in groups])
counts = np.array([[int(r["nTest"]) for r in row] for row in groups])
if not np.all(counts == counts[0]) or counts[0].sum() != 96 * 6:
    raise ValueError("Je Modell werden dieselben 576 Testfrequenzen erwartet.")

ink = "#172F46"
plt.rcParams.update({"font.size": 11, "text.color": ink, "xtick.color": ink, "ytick.color": ink})
fig = plt.figure(figsize=(14.5, 6.2))
ax = fig.add_axes([.195, .25, .267, .455])
heat = fig.add_axes([.598, .25, .368, .455])
fig.text(.035, .902, "Sprungbalken · Ein gemeinsames Netz oder vier spezialisierte Experten?",
         fontsize=18, weight="bold")
fig.text(.035, .828, "Multi-Fidelity-MLP   |   BFGS   |   384 Trainingsbalken   |   96 Testbalken   |   6 Eigenfrequenzen je Balken",
         fontsize=12)
for panel, title in [(ax, "MAPE insgesamt"), (heat, "MAPE nach 1D-Schwingungsfamilie")]:
    panel.text(0, 1.055, title, transform=panel.transAxes, weight="bold", fontsize=13)
    panel.spines[:].set_visible(False)
    panel.tick_params(length=0, pad=9)

ax.text(1.05, 1.055, "Mittelwert", transform=ax.transAxes, weight="bold")
ax.set_yticks(range(3), ["Ein Netz\n(bisheriges Modell)", "Ein Netz mit\n1D-Modeninformation", "Vier Experten\nnach 1D-Familie"])
ax.set_ylim(2.5, -.5)
ax.set_axisbelow(True)
ax.grid(axis="x", color="#DFE7EF")
ax.xaxis.set_major_locator(MaxNLocator(4))
ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:g}".replace(".", ",") + " %"))
ax.margins(x=.1)
for i, color in enumerate(["#1663AC", "#008176", "#CF6118"]):
    ax.scatter(overall[:, i], np.arange(3) + (i-1)*.19, s=56, color=color, label=f"Start {seeds[i]}")
ax.scatter(overall.mean(axis=1), range(3), s=120, marker="D", linewidth=1.8,
           edgecolor=ink, facecolor="none", label="Mittelwert über drei Netzstarts")
for i, value in enumerate(overall.mean(axis=1)):
    ax.text(1.05, i, pct(value), va="center", transform=ax.get_yaxis_transform(), weight="bold", fontsize=12)

cmap = matplotlib.colors.LinearSegmentedColormap.from_list("error", ["#EDF7F8", "#68B5C4"])
heat.imshow(errors, cmap=cmap, aspect="auto")
heat.set_yticks([])
labels = ["Biegung y", "Biegung z", "Torsion", "Längs"]
heat.set_xticks(range(4), [f"{label}\nn = {n}" for label, n in zip(labels, counts[0])])
for (i, j), value in np.ndenumerate(errors):
    heat.text(j, i, pct(value), ha="center", va="center", weight="bold", fontsize=12)
fig.legend(*ax.get_legend_handles_labels(), loc="lower left", bbox_to_anchor=(.026, .035),
           ncol=4, frameon=False, handletextpad=.38, columnspacing=1.2)
fig.text(.782, .075, "n = Anzahl der Testfrequenzen je Familie", ha="center")
fig.savefig(folder / "vergleich.png", dpi=180, facecolor="white")
plt.close(fig)
