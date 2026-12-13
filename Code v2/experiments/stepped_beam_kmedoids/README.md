# Sprungbalken – Auswahl mit k-Medoids

**Bei 96 Trainingsbalken ergab k-Medoids keine Verbesserung der mittleren Frequenzgenauigkeit.** Das Multi-Fidelity-MLP erreichte 0,4759 % MAPE auf den 96 Testbalken. Die ausgewogene Zufallsauswahl mit identischen Gruppenanteilen erreichte 0,4656 %. In fünf der zwölf gepaarten Vergleiche war die MAPE bei k-Medoids niedriger. Beim P95 lag k-Medoids mit 1,488 % knapp unter den 1,501 % der ausgewogenen Zufallsauswahl.

![Lernverfahren mit gleicher Architektur und unterschiedlicher Trainingsauswahl](vergleich.png)

## Fehler nach Sprungstärke

| Auswahl von 96 Balken | MAPE gesamt | Stark | Mittel | Schwach | P95 |
|---|---:|---:|---:|---:|---:|
| Zufall | 0,4566 % | 0,623 % | 0,405 % | 0,341 % | 1,422 % |
| Maximin mit gleichen Gruppenanteilen | 0,4570 % | 0,623 % | 0,428 % | 0,320 % | 1,451 % |
| Ausgewogener Zufall | 0,4656 % | 0,631 % | 0,424 % | 0,342 % | 1,501 % |
| k-Medoids mit gleichen Gruppenanteilen | 0,4759 % | 0,676 % | 0,419 % | 0,333 % | 1,488 % |
| Mehr starke Sprünge | 0,5056 % | 0,624 % | 0,457 % | 0,437 % | 1,538 % |

Die mittleren und schwachen Sprünge zeigten gegenüber der ausgewogenen Zufallsauswahl kleine Verbesserungen. Bei starken Sprüngen stieg der Fehler von 0,631 % auf 0,676 %. Jede Gruppe umfasst 32 Testbalken. Die bisherigen Werte stammen aus dem [Vergleich der Trainingsauswahlen](../stepped_beam_sampling/README.md).

## Was hat die Auswahl bewirkt?

Die Auswahl verwendet die fünf dimensionslosen Eingaben b/L, h₁/L, h₂/h₁, α und ν. Jede Spalte wird für die Abstandsberechnung anhand der 384 Kandidaten auf [0,1] skaliert. Für jede der drei Sprunggruppen wählt [MATLAB kmedoids](https://www.mathworks.com/help/stats/kmedoids.html) mit dem PAM-Algorithmus 32 reale Balken aus 128 Kandidaten. Der Algorithmus startet bei der jeweiligen ausgewogenen Zufallsauswahl und tauscht Balken aus, um die Summe der euklidischen Abstände zum jeweils nächsten ausgewählten Balken zu verkleinern. Die Auswahl nutzt ausschließlich Eingaben aus dem Trainingspool.

Für den Vergleich wurde für jeden der 384 Kandidaten der Abstand zum nächsten ausgewählten Balken derselben Gruppe bestimmt. Ausgewählte Balken haben Abstand null. Über alle Kandidaten und zwölf Auswahlen ging der Mittelwert von 0,2031 auf 0,1647 zurück, also um 18,9 %. Der Abstand sank bei allen zwölf Auswahlen. Die bessere Abdeckung nach diesem Maß übertrug sich auf dem vorliegenden Testdatensatz nicht auf die mittlere Frequenzgenauigkeit.

## Messung und Grenzen

- Zwölf Auswahlen mit Startwerten 20261201 bis 20261212, jeweils drei Netzstarts 42, 43 und 44. Alle 36 BFGS-Läufe endeten mit Status 1. Das Netz 5–12–6 lernt die logarithmische Korrektur der 1D-Frequenzen. Die Standardisierung im Netz nutzt ausschließlich die jeweilige Auswahl.
- Pro Lauf gingen 96 Testbalken mit je sechs Frequenzen in die MAPE ein. Der 548. kleinste der 576 absoluten relativen Fehler in Prozent liefert das P95. Die Kennzahlen werden zunächst über die drei Netzstarts und dann über die zwölf Auswahlen gemittelt. Die MAPE der zwölf Auswahlmittel reichte von 0,440 % bis 0,522 %.
- Die zwölf k-Medoids-Auswahlen waren verschieden, hatten paarweise aber im Mittel 78,7 von 96 Balken gemeinsam. Insgesamt wurden 153 der 384 Kandidaten verwendet. Die Testbalken 385 bis 480 entsprechen der Vorstudie. Dieser Vergleich ist explorativ.
- Die 20.736 Einzelvorhersagen wurden separat gegen die gespeicherten 3D-Referenzen ausgewertet. Gruppengrößen, Trennung von Training und Test sowie Kennzahlen stimmen überein. Alle FEM-Daten lagen vor.

## Reproduktion

In MATLAB aus `Code v2` mit `run("studies/stepped_beam_sampling/runStepKMedoids.m")` die neuen 36 Trainings wiederholen. Die [gemeinsame Studienfunktion](../../studies/stepped_beam_sampling/compareStepSampling.m) ersetzt dabei nur die k-Medoids-Ergebnisse. Für die erweiterte Grafik aus den beiden Ergebnistabellen `python studies/stepped_beam_sampling/plot_sampling.py --medoids` ausführen.

[Ergebnisse](summary.csv) · [Auswahlmittel](by_draw.csv) · [Einzelläufe](by_run.csv) · [Trainings-IDs](training_ids.csv) · [Vorhersagen](predictions.mat) · [MATLAB-Aufruf](../../studies/stepped_beam_sampling/runStepKMedoids.m)
