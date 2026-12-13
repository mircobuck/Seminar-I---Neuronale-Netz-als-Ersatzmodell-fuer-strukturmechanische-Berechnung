# Masterseminar I · Neuronale Ersatzmodelle

Arbeitsstand vom 12. Dezember 2026. Die [Gesamtstudie](main.pdf) umfasst den Forschungsstand und die Auswertung der drei mechanischen Aufgaben. Die [Literaturstudie](literaturstudie.pdf) enthält den Forschungsstand zusätzlich als eigenständige Fassung. Die Kapitel teilen sich dieselben Quelldateien. Die [Lernkurven](abbildungen/Lernkurven.pdf) liegen auch als [PNG](abbildungen/Lernkurven.png) vor.

## Ergebnisse lesen

- [Aggregierte Lernkurven](../../Code%20v2/experiments/stepped_beam_expert_curve/summary.csv) mit fünf Stufen und drei Modellen.
- [153 Einzelergebnisse](../../Code%20v2/experiments/stepped_beam_expert_curve/by_run.csv), [Vorhersagen](../../Code%20v2/experiments/stepped_beam_expert_curve/predictions.csv) und [Trainings-IDs](../../Code%20v2/experiments/stepped_beam_learningcurve/training_ids.csv).
- [Paarvergleiche](paarvergleich.csv) und [Bootstrap-Differenzen](bootstrap.csv) in Prozentpunkten. In den Paarvergleichen bedeutet `lt` einen kleineren Fehler. Das Resampling zieht ganze Testbalken innerhalb der drei Sprunggruppen. Alle Modelle bleiben fest.

`Baseline` bezeichnet das Rang-MLP mit sechs Ausgaben, `Shared` das gemeinsame Moden-MLP und `Experts` die vier fest nach 1D-Schwingungsfamilie zugeordneten Experten. Alle drei Varianten korrigieren das 1D-Modell. Die Test-IDs 385 bis 480 sind vom Training getrennt und aus Vorversuchen bekannt. Die Vorhersagen wurden ohne nachträgliche Sortierung ausgewertet.

## Reproduktion in drei unabhängigen Schritten

1. **PDFs aus dem gespeicherten Stand bauen.** In diesem Verzeichnis mit einer LaTeX-Installation einschließlich deutscher Sprachunterstützung, natbib und BibTeX die folgenden Befehle ausführen. Für die separate Literaturstudie `main` jeweils durch `literaturstudie` ersetzen. Die Abbildungen und der Tabellenkörper sind bereits enthalten.

```text
pdflatex -interaction=nonstopmode -halt-on-error main.tex
bibtex main
pdflatex -interaction=nonstopmode -halt-on-error main.tex
pdflatex -interaction=nonstopmode -halt-on-error main.tex
```

2. **Abbildungen und Kennzahlen aus CSV rekonstruieren.** Mit Python 3, NumPy, pandas und Matplotlib in diesem Verzeichnis `python grafiken.py` ausführen. Das Skript liest auch die früheren Hauptvergleiche aus dem parallelen Verzeichnis `Code v2`. Es überprüft 88.128 Vorhersagen auf Übereinstimmung der daraus berechneten Kennzahlen mit den MATLAB-Tabellen, vergleicht das Rang-MLP mit dem früheren Versuch und schreibt die Abbildungen, die Lernkurventabelle, den Bootstrap und die Paarvergleiche neu. Es führt weder FEM noch Netztraining aus. Einige Tabellen und der Fließtext des Berichts sind redaktionell gesetzt. Bei geänderten Daten müssen die Zahlen im Text erneut abgeglichen werden.

3. **Nur bei gewünschtem Neutraining.** Im Ordner `Code v2` mit MATLAB, Optimization Toolbox und Statistics and Machine Learning Toolbox folgenden Aufruf ausführen.

```matlab
run("studies/stepped_beam_experts/runStepExpertCurve.m")
```

Der [MATLAB-Einstieg](../../Code%20v2/studies/stepped_beam_experts/runStepExpertCurve.m) liest die 20 vorhandenen Referenzblöcke, berechnet die 1D-Lösungen und passt 306 Netze an. Er ersetzt im Ordner `experiments/stepped_beam_expert_curve` die drei Ergebnistabellen und die Modelle. Er vergleicht die Vorhersagen mit der archivierten Lernkurve und dem früheren Expertenversuch. Die Kreuzvalidierung und die älteren Modellvergleiche wurden für diese Ausarbeitung aus vorhandenen Ergebnissen übernommen.

## Umfang des ZIP-Pakets

Das Paket enthält die Berichtquellen, beide PDFs, Abbildungen, die für die neuen Lernkurven benötigten MATLAB-Dateien, die 480 Referenzen des Sprungbalkens, Gewichte und Tabellen sowie ausgewählte Vergleichsdaten der Vorstudien. Die Ordnerstruktur ab dem Projektverzeichnis bleibt erhalten. Der vollständige frühere Quellbaum und die Rohfelder der ersten Studien verbleiben im Projekt. Einzelne Verweise in älteren Berichten beziehen sich auf diesen vollständigen Baum.
