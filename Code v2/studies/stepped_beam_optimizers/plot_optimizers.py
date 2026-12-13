"""Plot the paired optimizer runs from the 384-beam experiment."""
import argparse
import csv
from pathlib import Path
from statistics import mean

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, MaxNLocator


parser = argparse.ArgumentParser(description="Trainingsverfahren für den Sprungbalken vergleichen.")
parser.add_argument("--direct", action="store_true", help="Klassisches MLP mit direkter Frequenzvorhersage")
direct = parser.parse_args().direct
experiment = "stepped_beam_direct_optimizers_384" if direct else "stepped_beam_optimizers_384"
model = "Klassisches MLP 8–12–6 · direkte Frequenzvorhersage" if direct else "Multi-Fidelity-MLP 5–12–6"
folder = Path(__file__).resolve().parents[2] / "experiments" / experiment
methods = ["BFGS", "Adam", "LM", "BR"]
seeds = [42, 43, 44]
with (folder / "by_run.csv").open(encoding="utf-8-sig", newline="") as file:
    rows = list(csv.DictReader(file))
data = {(row["method"], int(row["seed"])): row for row in rows}
if len(rows) != 12 or set(data) != {(m, s) for m in methods for s in seeds}:
    raise ValueError("Je Verfahren wird genau ein Lauf für die Starts 42, 43 und 44 benötigt.")

ink = "#172F46"
colors = ["#1663AC", "#008176", "#CF6118"]
plt.rcParams.update({"font.size": 11, "text.color": ink, "xtick.color": ink, "ytick.color": ink})
fig, axes = plt.subplots(1, 2, figsize=(13.5, 5.9), sharey=True)
fig.subplots_adjust(left=.215, right=.91 if direct else .93, bottom=.16, top=.72, wspace=.34)
fig.text(.032, .91, "Balken mit Höhensprung · Trainingsverfahren im Vergleich", size=19, weight="bold")
fig.text(.032, .848, f"{model}   |   384 Trainingsbalken   |   96 Testbalken   |   6 Eigenfrequenzen je Balken", size=12)

for ax, (key, title) in zip(axes, [("mapePct", "Mittlerer Fehler (MAPE)"), ("p95Pct", "95. Perzentil (P95)")]):
    ax.set_title(title + " in %", loc="left", fontsize=13, weight="bold", pad=11, color=ink)
    ax.text(1.04, 1.045, "Ø", transform=ax.transAxes, ha="left", weight="bold")
    for y, method in enumerate(methods):
        values = [float(data[method, seed][key]) for seed in seeds]
        avg = mean(values)
        ax.hlines(y, min(values), max(values), color="#AABAC9", linewidth=1.5)
        for i, value in enumerate(values):
            ax.scatter(value, y + (i-1)*.19, s=60, color=colors[i], label=f"Start {seeds[i]}", zorder=3)
        ax.scatter(avg, y, marker="D", s=125, facecolor="none", edgecolor=ink, linewidth=1.7,
                   label="Mittelwert der drei Starts", zorder=4)
        ax.text(1.04, y, f"{avg:.3f}".replace(".", ","), transform=ax.get_yaxis_transform(),
                va="center", weight="bold", size=12)
    ax.set_ylim(3.5, -.5)
    ax.margins(x=.09)
    ax.xaxis.set_major_locator(MaxNLocator(5))
    ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:g}".replace(".", ",")))
    ax.set_axisbelow(True)
    ax.grid(axis="x", color="#E0E7ED")
    ax.tick_params(length=0, pad=8)
    ax.spines[:].set_visible(False)

axes[0].set_yticks(range(4), ["BFGS", "Adam", "Levenberg–Marquardt\n(LM)",
                            "LM mit bayesscher\nRegularisierung (BR)"])
handles, labels = axes[0].get_legend_handles_labels()
fig.legend(handles[:4], labels[:4], loc="lower center", ncol=4, frameon=False, handletextpad=.45)
fig.savefig(folder / "vergleich.png", dpi=180, facecolor="white")
plt.close(fig)
