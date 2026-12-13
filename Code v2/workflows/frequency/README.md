# Eigenfrequenzen gepaarter Kragbalken

Dieser Versuch vergleicht zwei eigene Modellreihen für einen gleichförmigen und einen gestuften Kragbalken. Die sechs kleinsten freien Eigenfrequenzen sind nach aufsteigendem Rang in Hertz definiert. Bei einer Kreuzung kann derselbe Rang die Schwingungsfamilie wechseln. Die 1D-Schwingungsfamilien sind vor dem Aufruf eines Ersatzmodells verfügbar.

## Aufruf aus Code v2

```matlab
runFrequencyStudy("status")
runFrequencyStudy("all",3)
```

`status` liest die abgeschlossenen Phasen und zählt die gespeicherten Modellauswahlen, Modellbündel und neu gerechneten FEM-Fälle. Für die Trainingsdaten kommen zu den 384 neuen FEM-Fällen noch 384 übernommene Fälle hinzu. Der zweite Parameter von `all` steuert die parallele Berechnung. Null ist der serielle Standard. Positive Werte setzen die Parallel Computing Toolbox voraus. Mit MATLAB R2025b werden die Optimization Toolbox und die Statistics and Machine Learning Toolbox benötigt. Der vorhandene Hexaederlöser arbeitet mit MATLAB-Matrizen. Die letzte Phase nutzt Python 3 mit NumPy, pandas, SciPy und Matplotlib. Die Umgebungsvariable `FREQUENCY_PYTHON` kann eine ausführbare Python-Datei angeben.

Die Schritte lassen sich einzeln aufrufen. Ein Lauf in einem bereits angelegten Experiment setzt die Arbeit anhand abgeschlossener Phasen, FEM-Blöcke und Modellaufgaben fort. Nur einen Lauf je Ergebnisordner gleichzeitig starten. Bei Änderung des Versuchsplans ein neues Ausgabeverzeichnis wählen. Die Ausgaben dieser Serie liegen in `Code v2/experiments/frequency_v1`.

| Phase | Aufgabe |
|---|---|
| init | 16 Referenzblöcke der alten Sprungbalkenstudie übernehmen. Design der gepaarten Geometrien und Folds festlegen. |
| generateTraining | 384 gleichförmige Gegenstücke mit quadratischen Hexaedern lösen, Referenzen prüfen. |
| pilot | Nur mit Trainingsfällen Fit, Vorhersage, Modellgröße und Aufwand prüfen. |
| tune | Vierfache Kreuzvalidierung innerhalb jeder der 17 Auswahlen, je Geometrie und Modell. |
| train | Mit allen Fällen der jeweiligen Auswahl neu trainieren und Modelle speichern. |
| freeze | Modellzustände, Code, Konfigurationen und Datenzuordnung gegen Änderungen absichern. |
| generateTest | Erst jetzt 960 neue 3D-Testreferenzen erzeugen. |
| evaluate | Alle Ränge ohne Umsortieren oder Begrenzen gegen die jeweiligen Referenzen auswerten. |
| benchmark | 12 Paare seriell messen, dazu 12 Paare auf zwei Netzen samt Eigenformen prüfen. |
| report | Ergebnisse aus Einzelvorhersagen erneut auswerten und deutschen Bericht erstellen. |

## Stichprobe und Aussagegrenzen

Trainings-IDs 1–384 entsprechen der bestehenden Sprungbalkenstudie mit 16 getrennten Latin-Hypercube-Blöcken. Zu jedem Parametersatz wird ein gleichförmiger Balken mit derselben Ausgangshöhe, Breite, Länge, Dichte, Querkontraktionszahl und demselben Elastizitätsmodul berechnet. Für die virtuelle Unterteilung bei konstanter Höhe wird die Mitte gewählt. Die alten Tetraederergebnisse des einfachen Balkens werden nicht als Trainingsziele verwendet. Beide Geometrietypen werden separat trainiert.

- 384 neue Haupttestpaare, je 128 pro Drittel des Höhenverhältnisses. Das untere Drittel enthält die stärksten Sprünge.
- 48 zusätzliche Paare mit kleinen Frequenzabständen. Auf Basis von 10.000 Kandidaten bestimmen abwechselnd der einfache und der gestufte 1D-Balken die kleinste relative Nachbarlücke. Jedes Paar wird höchstens einmal gewählt.
- 48 Extrapolationspaare. Für jeden der sechs gemeinsamen Parameter liegen je vier Fälle um 5 bis 10 Prozent der Intervallbreite unter oder über dem Trainingsbereich.
- Die Zufallsströme 20270101 bis 20270104 definieren Haupttest, Lücken, Extrapolation und Folds. Die beiden Zusatzgruppen dienen der Diagnose und gehen nicht in die Hauptkennzahl ein.

Die Stichprobengröße orientiert sich an der Präzision des gepaarten Vergleichs. Bei 384 unabhängigen Paaren und ähnlicher Streuung in den drei Dritteln beträgt der Standardfehler der mittleren Fehlerdifferenz ungefähr 1/√384 = 5,1 % der Standardabweichung der Paardifferenzen. Ein punktweises 95-%-Intervall hätte bei Normalapproximation eine halbe Breite von rund 0,10 dieser Standardabweichung. Die tatsächliche Breite in Prozentpunkten hängt von den beobachteten Fehlern ab. Für die 30 Hauptvergleiche wertet der Bericht die Paarunterschiede geschichtet aus und korrigiert die p-Werte nach Holm.

Die Stufen 24, 48, 96 und 192 haben vier Auswahlen. Die Stufe 384 hat nur eine. Die Aufteilung einer Geometrie in sechs Frequenzzeilen vergrößert die Zahl unabhängiger Fälle nicht. Bei den kleinen Datenmengen gibt es Grenzen für die Aussagen über seltene Schwingungsfamilien. Die Neuheit des Abschlusstests gilt für die gesamte Serie. Die Forschungsfragen und Teile der Architekturen beruhen auf älteren Ergebnissen.

## Modellwahl

Die fünf Verfahren MLP, RBF, POD-MLP, POD-GPR und GPR werden mit vier Aufgaben kombiniert. Direkt bedeutet Rohparameter auf Hz. Skaliert bedeutet dimensionslose Eingaben auf den Logarithmus der Frequenz geteilt durch die Frequenzskala √(E/ρ)/L. Die beiden Multi-Fidelity-Varianten lernen log(f3D/f1D) aus denselben dimensionslosen Eingaben, optional ergänzt um binäre Kennungen für Familie und Ordnung jedes 1D-Rangs. Für diese Matrix werden sechs Zielspalten gemeinsam verwaltet. Die skalierte Variante ist eine zusätzliche Kontrolle zur Trennung von Skalierung und 1D-Korrektur.

Die fünf festen Kontrollen sind die 1D-Rechnung, eine konstante und eine lineare Log-Korrektur sowie das frühere Moden-MLP mit einem Ausgang und die vier fest nach Familie zugeordneten Experten. Ohne passenden Experten bleibt die 1D-Frequenz erhalten. Eine ungestufte Geometrie liefert konstante Stufenparameter. Konstante Merkmale werden für die Matrix aus dem Trainingsanteil erkannt und entfernt. RBF verwendet fest gewählte Gaußzentren und eine lineare Ridge-Ausgabe. POD-Rang sechs ist ein Koordinatenwechsel. Die GPR nutzt je Ausgang exakte Kovarianzmatrizen und optimiert die logarithmierten Skalen per marginaler Likelihood.

Die Vorauswahl der Netze erfolgt mit Start 42. Zwei Kandidaten werden durch 43 und 44 ergänzt. GPR und RBF sind deterministisch. Sortiert wird nach mittlerer MAPE, mittlerem P95 und der vorab festgelegten Reihenfolge der Kandidaten. Fehlgeschlagene Folds disqualifizieren einen Kandidaten. Optimierungsstatus, fehlgeschlagene Versuche und Laufzeiten werden separat gespeichert. Die Lernkurven stellen Läufe einzeln und aggregiert dar. Verglichen werden feste Mittel über die Starts und keine Ensembles.

## Daten und Prüfungen

`design.csv`, `folds.csv` und `parameters.csv` beschreiben den Versuchsplan. `validation.csv` enthält die einzelnen Folds. `choices.csv` und `costs.csv` dokumentieren die Modellwahl und die gemessenen Kosten. `models/` enthält je Konfiguration ein Bündel mit allen finalen Starts, jeweils unter `r.nets`. Die Vorhersagen stehen in `predictions.csv`. Die Zeitmessung schließt die 1D-Lösung nur für Modelle ein, die sie benötigen. Bei parallelem Training sind die summierten Einzelzeiten keine gemessene Gesamtzeit.

Die Frequenzen der Netzkontrolle werden nach Rang und zusätzlich nach maximaler Gesamtübereinstimmung der 3D-Eigenformen verglichen. Die MAC-Prüfung arbeitet mit normierten Abtastpunkten auf beiden Netzen. Markierungen für Verwechslungen und kleine Abstände haben diagnostischen Charakter. Das Hauptziel bleibt der Frequenzrang.

```matlab
results = runtests("tests/FrequencyStudyTest.m");
assertSuccess(results)
```
