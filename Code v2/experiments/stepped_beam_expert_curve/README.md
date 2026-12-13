# Sprungbalken · Lernkurven mit Modeninformation

**Ab 48 Trainingsbalken senkten beide Varianten mit Modeninformation den mittleren absoluten prozentualen Fehler (MAPE) in allen 39 gepaarten Vergleichen gegenüber dem bisherigen Multi-Fidelity-MLP.** Bei 24 Balken schnitt das bisherige Netz im Mittel am besten ab. Bei 96 lagen die vier Experten im Mittel knapp vorn. Hier erzielten beide Varianten je sechs der zwölf besten Einzelwerte. Das gemeinsame Netz erreichte dabei das günstigere mittlere P95 (0,903 % gegenüber 0,962 %) und den kleineren Maximalfehler (5,460 % gegenüber 7,012 %).

| Trainingsbalken | Läufe je Modell | MAPE bisheriges MLP | MAPE gemeinsames Netz | MAPE vier Experten |
|---:|---:|---:|---:|---:|
| 24 | 12 | **0,743 %** | 1,012 % | 0,836 % |
| 48 | 12 | 0,670 % | **0,445 %** | 0,470 % |
| 96 | 12 | 0,481 % | 0,290 % | **0,282 %** |
| 192 | 12 | 0,384 % | **0,217 %** | 0,224 % |
| 384 | 3 | 0,324 % | **0,193 %** | 0,208 % |

Mit 96 Trainingsbalken unterschritten 9 der 12 Läufe des gemeinsamen Netzes und 11 der 12 Expertenläufe den mittleren Fehler des bisherigen MLP mit 384 Trainingsbalken. Die Reihenfolge der Frequenzen ist ein eigenes Kriterium. Bei 384 Balken ergaben sich je Start im Mittel 2,0 Testbalken mit einer Rangvertauschung beim bisherigen Netz, 5,7 beim gemeinsamen Netz und 3,3 bei den Experten.

## Versuchsaufbau

Die [17 Trainingsmengen](../stepped_beam_learningcurve/training_ids.csv) sind mit der [bisherigen Lernkurve](../stepped_beam_learningcurve/README.md) identisch. Bis einschließlich 96 Balken sind die vier Teilmengen je Größe disjunkt. Bei 192 Balken kommt jeder Trainingsbalken in zwei Auswahlen vor. Bei 384 bleibt nur die Gesamtmenge. Jede Auswahl wird mit den drei Startwerten 42 bis 44 trainiert. Die 96 Testbalken (IDs 385 bis 480) sind in allen Läufen gleich. Die 51 Kombinationen sind daher keine 51 unabhängigen Stichproben.

Die drei [Modellvarianten](../stepped_beam_experts/README.md) lernen die logarithmische Korrektur von 1D- zu 3D-Frequenzen nach Rang. `Baseline` gibt sechs Werte aus, `Shared` verarbeitet pro Zeile eine 1D-Modenkennung und `Experts` wählt über die 1D-Familie eines von vier Netzen. Alle 306 Netze verwenden dieselbe BFGS-Konfiguration wie in der Vorstudie. Nur die jeweiligen Trainingsdaten bestimmen die Standardisierung und die Gewichte. Es gab keine neue Hyperparametersuche und keine neuen 3D-FEM-Rechnungen.

Bei 24 Balken stehen dem axialen Experten je Auswahl nur 5, 3, 4 bzw. 3 Beispiele zur Verfügung. Alle vier Familien sind in jeder Auswahl vertreten. T2 tritt im gesamten Trainingspool einmal auf und fehlt unter den sechs niedrigsten Testfrequenzen aller 96 Balken. Für diese Torsionsordnung ist keine Testaussage möglich. Die Zuordnung stammt aus dem 1D-Modell. Die physikalische Identität der 3D-Moden bleibt bei Kreuzungen offen. Der bekannte Testdatensatz erlaubt einen direkten Vergleich der Lernkurven. Eine unabhängige Bestätigung auf neuen Geometrien steht aus.

## Kennzahlen und Nachprüfung

Die [Einzelläufe](by_run.csv) fassen je 576 absolute relative Fehler in Prozent zusammen als Mittelwert (MAPE), 548. kleinster Wert (P95) und Maximum. `allSixWithin1Pct` zählt Balken mit höchstens 1 % Fehler auf jedem Rang, `unsortedBeams` Balken mit mindestens einer absteigenden Frequenzfolge. Die [Übersicht](summary.csv) mittelt MAPE, P95 und beide Anzahlen über die Läufe je Modell und Größe. Sie zeigt außerdem das Maximum aller Fehler sowie den kleinsten und größten MAPE-Wert eines Laufs. Alle Ränge bleiben in der vorhergesagten Reihenfolge.

BFGS lieferte für alle 306 Netze den Status 1. In den exportierten CSV-Dateien stimmen alle 29.376 Vorhersagen des bisherigen Multi-Fidelity-MLP mit der früheren Lernkurve überein. Das gilt auch für alle 5.184 Vorhersagen der drei Modelle gegenüber dem früheren Test mit 384 Trainingsbalken. Eine separate Nachrechnung in Python verifizierte Trainings-IDs, Standardisierungen, Tabellenkennzahlen und alle 88.128 Vorhersagen aus den gespeicherten Gewichten. Die maximale Frequenzdifferenz lag unter 1,01 · 10⁻¹¹ Hz.

Aus `Code v2` mit `run("studies/stepped_beam_experts/runStepExpertCurve.m")` wiederholen. Der [MATLAB-Code](../../studies/stepped_beam_experts/runStepExpertCurve.m) ersetzt die drei CSV-Dateien und [models.mat](models.mat) in diesem Ordner. Dort gehört `fits{i,j}` zur Auswahl `splits(i)` und zum Start `seeds(j)`. Die [Vorhersagen](predictions.csv) stehen je Modell in Hz neben der 1D- und 3D-Referenz.
