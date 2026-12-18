# Bestätigungstest an 384 neuen Balkenpaaren

**Top 3 im unabhängigen Test**  
GPR · DeepONet · PINN

Im [explorativen Vergleich](REPORT.md) lautete die Reihenfolge DeepONet · GPR · PINN. Dieselben drei Verfahren erreichen die Top 3, ihre Reihenfolge ändert sich.

[Architekturen und Optimierer](VERFAHREN.md) · [Versuchsplan und Reproduktion](../../workflows/frequency_sweep/README.md)

![Vergleich der Gesamtränge und Häufigkeiten unter den ersten drei](confirmation.png)

Alle sieben Verfahren verwenden die bereits gewählten Modelle mit Modeninformation und 384 Trainingsbalken je Geometrie. Beide Geometrien tragen je die Hälfte zum Mittelrang bei. Je Geometrie entscheidet die kleinere Frequenz-MAPE, dann das kleinere P95. Bei gleichem Mittelrang entscheiden MAPE und P95 am Sprungbalken.

| Gesamtplatz und Modell | Gleichförmig | Mit Sprung | Mittelrang | Top 3 im Bootstrap |
| --- | ---: | ---: | ---: | ---: |
| 1. GPR | 1 | 2 | 1,5 | 100,0 % |
| 2. DeepONet | 3 | 1 | 2,0 | 99,6 % |
| 3. PINN | 2 | 3 | 2,5 | 99,5 % |
| 4. MLP | 4 | 5 | 4,5 | 0,9 % |
| 5. POD-GPR | 7 | 4 | 5,5 | 0,0 % |
| 6. POD-MLP | 6 | 6 | 6,0 | 0,0 % |
| 7. RBF | 5 | 7 | 6,0 | 0,0 % |

## Wie groß ist der Abstand an der Spitze?

Die Tabelle zeigt die Frequenz-MAPE von DeepONet minus GPR in Prozentpunkten. Ein positiver Wert spricht für GPR. Schließt das Intervall null ein, lässt sich ein Vorsprung auf dieser Stichprobe statistisch nicht klar abgrenzen.

| Balken | Abstand | Gepaartes 95-%-Intervall | Enthält null? |
| --- | ---: | ---: | ---: |
| Gleichförmiger Balken | 0,00127 | [-0,00021, 0,00336] | ja |
| Sprungbalken | -0,00707 | [-0,01282, -0,00151] | nein |

## Wo liegt die Grenze zwischen Platz 3 und 4?

Gesamtplatz 3 belegt **PINN** vor **MLP**. Die Mittelränge unterscheiden sich um 2,0. Für dieses feste Modellpaar reicht das 95-%-Bootstrap-Intervall des Mittelrangabstands von 0,5 bis 2,5. Positive Werte sprechen für PINN. In 99,1 % der Stichproben schaffen es insgesamt dieselben drei Verfahren unter die ersten drei, unabhängig von ihrer Reihenfolge.

Je Geometrie zeigt die Tabelle den Abstand der dort Dritt- und Viertplatzierten. Die Differenz ist die Frequenz-MAPE von Platz 4 minus Platz 3 in Prozentpunkten.

| Balken | Platz 3 | Platz 4 | Abstand | Gepaartes 95-%-Intervall | Enthält null? |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gleichförmiger Balken | DeepONet | MLP | 0,00071 | [-0,00200, 0,00285] | ja |
| Sprungbalken | PINN | POD-GPR | 0,00188 | [-0,00600, 0,01004] | ja |

## Fehler gegenüber der 3D-FEM

Alle Fehler in %. Die MAPE misst die mittlere absolute relative Abweichung. P95 ist das 95. Perzentil der Fehler der ersten sechs Eigenfrequenzen. Für λ = (2πf)² wird der relative Fehler vor der Mittelung berechnet. Die Kontrolle mit ausgeschaltetem Physikterm bleibt außerhalb der Rangliste.

### Sprungbalken

| Modell | MAPE f | P95 | Maximum | MAPE λ |
| --- | ---: | ---: | ---: | ---: |
| DeepONet | 0,0750 | 0,2568 | 6,509 | 0,1501 |
| GPR | 0,0821 | 0,3325 | 4,352 | 0,1640 |
| PINN | 0,1051 | 0,4301 | 4,144 | 0,2101 |
| POD-GPR | 0,1069 | 0,4219 | 4,733 | 0,2139 |
| MLP | 0,1903 | 0,6993 | 5,249 | 0,3807 |
| POD-MLP | 0,2235 | 0,7879 | 5,784 | 0,4471 |
| RBF | 0,2538 | 1,0140 | 7,930 | 0,5081 |
| PINN mit β = 0 | 0,1203 | 0,4896 | 4,470 | 0,2407 |

Die Differenz der Frequenz-MAPE von PINN minus Kontrolle beträgt -0,01527 Prozentpunkte mit einem gepaarten 95-%-Intervall von [-0,02165, -0,00929]. Negative Werte sprechen für den Physikterm.

### Gleichförmiger Balken

| Modell | MAPE f | P95 | Maximum | MAPE λ |
| --- | ---: | ---: | ---: | ---: |
| GPR | 0,0065 | 0,0171 | 1,052 | 0,0129 |
| PINN | 0,0067 | 0,0158 | 0,917 | 0,0135 |
| DeepONet | 0,0077 | 0,0128 | 2,482 | 0,0155 |
| MLP | 0,0084 | 0,0278 | 0,414 | 0,0169 |
| RBF | 0,0096 | 0,0320 | 0,470 | 0,0191 |
| POD-MLP | 0,0105 | 0,0353 | 0,475 | 0,0209 |
| POD-GPR | 0,0117 | 0,0423 | 0,866 | 0,0234 |
| PINN mit β = 0 | 0,0101 | 0,0344 | 0,701 | 0,0202 |

Die Differenz der Frequenz-MAPE von PINN minus Kontrolle beträgt -0,00334 Prozentpunkte mit einem gepaarten 95-%-Intervall von [-0,00534, -0,00116]. Negative Werte sprechen für den Physikterm.

## Wo entstehen große Einzelfehler?

Bei allen sieben Verfahren liegt das Maximum am selben Sprungbalken mit Paar-ID 20081. Dort fällt die Höhe auf 30,3 % der Ausgangshöhe. Der Sprung liegt bei 74,4 % der Länge.

Die ersten drei Zahlenspalten zeigen die Frequenz-MAPE in % für jeweils 128 Balken im unteren, mittleren und oberen Drittel von h₂/h₁. Die letzten Spalten nennen den größten Einzelfehler über alle Balken, Ränge und Starts des jeweiligen Modells.

| Modell | Stark | Mittel | Schwach | Paar | Rang | Maximum (%) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| DeepONet | 0,1299 | 0,0515 | 0,0437 | 20081 | 4 | 6,509 |
| GPR | 0,1368 | 0,0559 | 0,0535 | 20081 | 5 | 4,352 |
| PINN | 0,1893 | 0,0703 | 0,0555 | 20081 | 4 | 4,144 |
| POD-GPR | 0,1867 | 0,0718 | 0,0623 | 20081 | 4 | 4,733 |
| MLP | 0,3042 | 0,1288 | 0,1378 | 20081 | 4 | 5,249 |
| POD-MLP | 0,3586 | 0,1522 | 0,1597 | 20081 | 4 | 5,784 |
| RBF | 0,4394 | 0,1992 | 0,1229 | 20081 | 4 | 7,930 |

**Nachträgliche Netzprüfung für Paar 20081.** Beim Übergang von Netzteiler 3 auf 4 ändert sich die Frequenz auf Rang 4 von 1066,23 auf 1063,70 Hz. Über alle sechs Ränge beträgt die größte Änderung 0,237 %. Sie ist deutlich kleiner als die beobachteten Spitzenfehler. Diese Einzelprüfung belegt keine Netzkonvergenz. Der Balken und die ursprünglichen 3D-Werte bleiben in der Auswertung enthalten. [Netzvergleich](worst_mesh.csv) · [Extremfälle und Eingaben](confirmation_extremes.csv)

## Vorhersagezeit

Millisekunden einschließlich 1D-Rechnung für das erste gespeicherte Modell je Verfahren. Beim Einzelfall zählt der Median von zwölf Fallmedianen aus je 30 Messungen nach Warmlauf. Die gemeinsame Rechnung für alle 384 Balken zeigt den Median aus drei Durchläufen.

| Modell | Gleichförmig, einzeln | Mit Sprung, einzeln | Gleichförmig, 384 | Mit Sprung, 384 |
| --- | ---: | ---: | ---: | ---: |
| GPR | 1,78 | 1,48 | 437,06 | 275,33 |
| DeepONet | 1,15 | 1,27 | 235,04 | 209,66 |
| PINN | 1,18 | 1,42 | 234,89 | 241,82 |
| MLP | 1,51 | 1,15 | 281,64 | 229,49 |
| POD-GPR | 1,57 | 1,37 | 275,85 | 257,39 |
| POD-MLP | 1,44 | 0,94 | 244,37 | 215,95 |
| RBF | 1,27 | 1,27 | 228,49 | 241,07 |
| PINN mit β = 0 | 1,30 | 1,36 | 221,22 | 245,43 |

## Aussagekraft

Die 768 neuen 3D-Rechnungen im bisherigen Parameterbereich haben ein maximales relatives Residuum von 6,32e-09. Das Basisnetz bleibt die Referenz. Die Ergebnisse gelten für diesen Rechenfall und erlauben keine direkte Aussage zur Genauigkeit an realen Bauteilen.

Für die neuronalen Verfahren zählen die Fehler der Starts 42, 43 und 44 gleich stark. P95 ist der sortierte Wert an Position ⌈0,95 n⌉ je Lauf. Das Maximum gilt über alle Läufe. Die Vorhersagen bleiben in Originalreihenfolge.

Die fünf bisherigen Verfahren verwenden ihre archivierten Gewichte. PINN und DeepONet hatten eine umfangreichere Hyperparametersuche. Für den Vergleich zählen die bei den jeweiligen Rechenbudgets erreichten Modelle. Das parametrische PINN nutzt die Skalierungsgesetze für Länge, E-Modul und Dichte als Physikterm.

Der Bootstrap zieht 10.000-mal je 128 ganze Paare mit Zurücklegen aus jedem Drittel des Höhenverhältnisses (Start 20261213). Die Häufigkeiten messen die Empfindlichkeit gegenüber der Testauswahl bei festen Modellen. Die 95-%-Intervalle sind punktweise. Sie berücksichtigen weder neue Trainingsstichproben noch die nachträgliche Auswahl der Vergleiche zwischen Platz 3 und 4.

[Rangliste](confirmation_ranking.csv) · [Kennzahlen](confirmation_summary.csv) · [Läufe](confirmation_runs.csv) · [Gepaarte Differenzen B − A](confirmation_paired.csv) · [3D-Referenzen](confirmation.csv) · [Einzelprognosen](confirmation_predictions.csv)
