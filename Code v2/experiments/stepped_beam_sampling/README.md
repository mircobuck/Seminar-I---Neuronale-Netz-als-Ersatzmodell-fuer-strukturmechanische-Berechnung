# Sprungbalken – wie wichtig ist die Auswahl der Trainingsbalken?

**Eine gezielte Auswahl von 96 Balken erreichte in diesem Vergleich nicht die mittlere Genauigkeit von 192 zufällig ausgewählten Balken.** Bei 96 Trainingsbalken lagen Zufall und Maximin fast gleichauf. Mit 192 statt 96 zufällig ausgewählten Balken fiel der mittlere absolute relative Fehler von 0,4566 % auf 0,3765 %. Das entspricht einer relativen Reduktion um 17,5 %.

![Fehler über zwölf Auswahlen und je drei Netzstarts](vergleich.png)

## Genauigkeit auf denselben 96 Testbalken

| Auswahl | MAPE | Spanne der zwölf Auswahlmittel | P95 | Alle sechs innerhalb 1 %, Ø von 96 |
|---|---:|---:|---:|---:|
| Zufall, 96 | 0,4566 % | 0,422–0,502 % | 1,422 % | 57,1 |
| Ausgewogen, 96 | 0,4656 % | 0,406–0,509 % | 1,501 % | 55,8 |
| Maximin, 96 | 0,4570 % | 0,409–0,504 % | 1,451 % | 55,3 |
| Mehr starke Sprünge, 96 | 0,5056 % | 0,463–0,575 % | 1,538 % | 51,8 |
| Zufall, 192 | **0,3765 %** | **0,362–0,399 %** | **1,196 %** | **67,9** |

Die zwölf 192er-Auswahlen lagen nach Mittelung über die drei Netzstarts alle unter 0,4 % MAPE. Keine der 96er-Auswahlen erreichte diese Marke. Bei 96 zufällig gewählten Trainingsfällen blieben elf von zwölf Auswahlmitteln unter 0,5 %. Diese Schwellen beschreiben die vorliegenden Versuche. Eine garantierte Mindestzahl von FEM-Berechnungen lässt sich daraus nicht ableiten.

## Wirkung auf die einzelnen Sprungstärken

| Auswahl | Stark | Mittel | Schwach |
|---|---:|---:|---:|
| Zufall, 96 | 0,623 % | 0,405 % | 0,341 % |
| Ausgewogen, 96 | 0,631 % | 0,424 % | 0,342 % |
| Maximin, 96 | 0,623 % | 0,428 % | 0,320 % |
| Mehr starke Sprünge, 96 | 0,624 % | 0,457 % | 0,437 % |
| Zufall, 192 | 0,520 % | 0,341 % | 0,268 % |

Die Übergewichtung starker Sprünge verbesserte die MAPE dieser Gruppe gegenüber der ausgewogenen Auswahl von 0,631 % auf 0,624 %. Bei schwachen Sprüngen stieg sie von 0,342 % auf 0,437 %. Insgesamt schnitt die Übergewichtung in allen zwölf Paaren schlechter ab als die ausgewogene Variante. Maximin unterbot Zufall in sechs von zwölf Paaren.

## Versuchsaufbau

Das Multi-Fidelity-MLP mit fünf Eingaben, zwölf tanh-Neuronen und sechs linearen Ausgaben lernt je Frequenzrang log(f₃ᴰ/f₁ᴰ). Trainiert wurde mit [dem bisherigen BFGS-Verfahren](../../workflows/stepped_beam/+stepstudy/mlp.m) und L2-Faktor 0,001. Die Standardisierung der Eingaben und Ziele basiert jeweils auf den ausgewählten Trainingsbalken. Die Sprungstärke folgt den drei vorab festgelegten gleich breiten Abschnitten des Intervalls für h₂/h₁ von 0,30 bis 0,95. Das untere Drittel enthält die stärksten Sprünge.

Aus dem vorhandenen Pool der Balken 1–384 entstehen zwölf zufällige Reihenfolgen mit den Startwerten 20261201 bis 20261212. Für jede Reihenfolge gelten dieselben fünf Auswahlregeln.

- **Zufall 96** nimmt die ersten 96 Einträge ohne Zurücklegen.
- **Ausgewogen** nimmt die ersten 32 Einträge jeder Sprunggruppe.
- **Maximin** startet beim ersten Eintrag und nimmt schrittweise den Kandidaten mit dem größten Mindestabstand zu den schon gewählten Punkten. Jede Gruppe erhält 32 Plätze. Verwendet wird der euklidische Abstand in den fünf anhand der Kandidatenbereiche auf [0,1] skalierten Eingaben b/L, h₁/L, h₂/h₁, α und ν. Die Auswahl ist eine schrittweise Näherung.
- **Mehr starke Sprünge** nimmt die ersten 48 starken, 24 mittleren und 24 schwachen Sprünge.
- **Zufall 192** ergänzt die 96 zufällig gewählten Balken um die nächsten 96 derselben Reihenfolge.

Jede der 60 Auswahlen wird mit den drei Netzstarts 42, 43 und 44 trainiert. Bei der ersten Ziehung enthielt die Zufallsauswahl bereits genau 32 Balken je Gruppe und stimmte daher mit der ausgewogenen Auswahl überein. Es gab 59 unterschiedliche Teilmengen. Überlappungen zwischen den Auswahlen sind Teil des Versuchsplans. Weder Testeingaben noch FEM-Ergebnisse bestimmen die Auswahl.

Der Test umfasst stets die Balken 385–480 mit je 32 Fällen pro Sprunggruppe. Jeder Lauf liefert 576 absolute relative Fehler gegen die 3D-FEM in Prozent. P95 bezeichnet den 548. kleinsten Fehler je Lauf. Die Statistik wird zuerst über drei Netzstarts und dann über zwölf Auswahlen gemittelt. Die Spanne beschreibt die Streuung der zwölf Auswahlmittel. Die 180 Fits erhielten alle den MATLAB-Status 1. Eine getrennte Auswertung bestätigte die Aufteilung, die Gruppengrößen und die Kennzahlen aus 103.680 Frequenzvorhersagen.

## Grenzen und Einordnung

Die [bisherige Lernkurve](../stepped_beam_learningcurve/README.md) verwendete bei 96 Fällen vier disjunkte Auswahlen aus je vier vollständigen Latin-Hypercube-Blöcken und erreichte 0,481 % MAPE. Hier wurden Teilmengen neu aus dem bereits geschichteten Pool gezogen. Die Studie lässt offen, wie neu erzeugte Latin-Hypercube- oder Sobol-Pläne abschneiden. Alle Referenzen lagen vor, sodass keine zusätzliche 3D-FEM nötig war. Gemessen wurde die Genauigkeit bei unterschiedlicher Zahl verwendeter Referenzen. Der Testdatensatz war bereits bekannt. Für eine unabhängige Bestätigung wären neue Testgeometrien erforderlich.

## Dateien und Wiederholung

[MATLAB-Skript](../../studies/stepped_beam_sampling/runStepSampling.m) · [Grafikskript](../../studies/stepped_beam_sampling/plot_sampling.py) · [Ergebnistabelle](summary.csv) · [Auswahlmittel](by_draw.csv) · [Einzelläufe](by_run.csv) · [Trainingsbalken](training_ids.csv) · [Frequenzen in Hz](predictions.mat)

In MATLAB aus dem Ordner `Code v2` mit `run("studies/stepped_beam_sampling/runStepSampling.m")` wiederholen. Die Tabellen und Vorhersagen in diesem Ergebnisordner werden ersetzt. In der MAT-Datei gehört `freq(:,:,k)` zur k-ten Datenzeile von `by_run.csv`. Die Grafik lässt sich aus dieser Tabelle mit `python studies/stepped_beam_sampling/plot_sampling.py` erneut erstellen.
