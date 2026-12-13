"""Summarize paired training selections for the stepped-beam study."""
import argparse
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, MaxNLocator
import numpy as np


parser = argparse.ArgumentParser(description="Auswahl der Trainingsbalken vergleichen.")
parser.add_argument("--medoids", action="store_true", help="k-Medoids in den Vergleich aufnehmen")
medoids = parser.parse_args().medoids
experiments = Path(__file__).resolve().parents[2] / "experiments"
folders = [experiments / "stepped_beam_sampling"]
designs = {
    "Random96": "Zufall · 96",
    "Balanced96": "Ausgewogen · 96\n32 je Gruppe",
    "Maximin96": "Maximin · 96\n32 je Gruppe",
    "KMedoids96": "k-Medoids · 96\n32 je Gruppe",
    "Strong96": "Starke Sprünge · 96\n48 / 24 / 24",
    "Random192": "Zufall · 192",
}
if medoids:
    folders.append(experiments / "stepped_beam_kmedoids")
else:
    del designs["KMedoids96"]
keys = [(d, i, s) for d in designs for i in range(1, 13) for s in (42, 43, 44)]
rows = []
for folder in folders:
    with (folder / "by_run.csv").open(encoding="utf-8-sig", newline="") as file:
        rows.extend(csv.DictReader(file))
data = {(r["design"], int(r["draw"]), int(r["seed"])): r for r in rows}
if len(rows) != len(keys) or set(data) != set(keys):
    raise ValueError("Je Verfahren werden 12 Auswahlen mit den Netzstarts 42, 43 und 44 erwartet.")
fields = ["mapePct", "strongPct", "mediumPct", "weakPct"]
values = np.array([[float(data[k][f]) for f in fields] for k in keys])
draws = values.reshape(len(designs), 12, 3, 4).mean(axis=2)
avg = draws.mean(axis=1)


def pct(value):
    return f"{value:.3f}".replace(".", ",") + " %"


ink, blue = "#172F46", "#1663AC"
plt.rcParams.update({"font.size": 11, "text.color": ink, "xtick.color": ink, "ytick.color": ink})
fig, (ax, heat) = plt.subplots(1, 2, figsize=(14, 8.4 if medoids else 7), width_ratios=[1.32, 1])
fig.subplots_adjust(left=.215, right=.965, bottom=.19, top=.71, wspace=.44)
fig.text(.035, .915, "Sprungbalken · Wie wirkt sich die Auswahl der Trainingsbalken aus?",
         size=18, weight="bold")
fig.text(.035, .852, "MF-MLP 5–12–6   |   BFGS   |   96 Testbalken   |   6 Eigenfrequenzen je Balken",
         size=12)
for panel, title in [(ax, "MAPE insgesamt"), (heat, "MAPE nach Stärke des Höhensprungs")]:
    panel.text(0, 1.13, title, transform=panel.transAxes, weight="bold", size=13)
    panel.tick_params(length=0, pad=8)
    panel.spines[:].set_visible(False)

ax.text(1.05, 1.035, "Mittelwert", transform=ax.transAxes, weight="bold")
for y, series in enumerate(draws[:, :, 0]):
    # Stagger nearby values vertically without shifting the measured errors.
    ax.scatter(np.sort(series), y + np.tile([-.17, .17, 0], 4), s=38, color=blue,
               alpha=.8, label="Eine Auswahl, gemittelt über drei Netzstarts")
    ax.scatter(avg[y, 0], y, marker="D", s=95, edgecolor=ink, facecolor="white",
               linewidth=2, zorder=3, label="Mittelwert der zwölf Auswahlen")
    ax.text(1.05, y, pct(avg[y, 0]), transform=ax.get_yaxis_transform(), va="center",
            weight="bold", size=12)
ax.set_yticks(range(len(designs)), designs.values())
ax.set_ylim(len(designs) - .5, -.5)
ax.margins(x=.08)
ax.xaxis.set_major_locator(MaxNLocator(5))
ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{x:g}".replace(".", ",") + " %"))
ax.set_axisbelow(True)
ax.grid(axis="x", color="#E0E7ED")

cells = avg[:, 1:]
scale = matplotlib.colors.LinearSegmentedColormap.from_list("error", ["#EDF7F8", "#68B5C4"])
heat.imshow(cells, aspect="auto", cmap=scale)
heat.set_xticks(range(3), ["Stark", "Mittel", "Schwach"])
heat.xaxis.tick_top()
heat.set_yticks([])
for (i, j), value in np.ndenumerate(cells):
    heat.text(j, i, pct(value), va="center", ha="center", size=12, weight="bold")
heat.text(.5, -.105, "Je 32 Testbalken pro Gruppe", transform=heat.transAxes, ha="center")
handles, labels = ax.get_legend_handles_labels()
fig.legend(handles[:2], labels[:2], loc="lower center", ncol=2, frameon=False, handletextpad=.45)
fig.savefig(folders[-1] / "vergleich.png", dpi=180, facecolor="white")
plt.close(fig)
