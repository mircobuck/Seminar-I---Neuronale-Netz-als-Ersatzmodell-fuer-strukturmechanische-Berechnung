# DeepONet und parametrisches PINN für die ersten sechs Eigenwerte

Explorativer Nachtrag zur [Frequenzstudie](../frequency_v1/REPORT.md) vom 13.12.2026 · [Versuchsplan, Physik und MATLAB-Aufruf](../../workflows/frequency_neural/README.md)

[Empfehlung und Grenzen dieses Laufs](EINORDNUNG.md)

## Entscheidung bei 384 Trainingsbalken

**Sprungbalken.** Unter den fünf hier verglichenen Lernverfahren liegt GPR bei der Frequenz-MAPE vorn (0,0747 %). Von den beiden neuen Ansätzen erreicht DeepONet den kleineren Fehler (0,1246 %).

**Gleichförmiger Balken.** Unter den fünf hier verglichenen Lernverfahren liegt GPR bei der Frequenz-MAPE vorn (0,0052 %). Von den beiden neuen Ansätzen erreicht DeepONet den kleineren Fehler (0,0081 %).

Die Hauptkennzahl ist wie bisher der mittlere absolute relative Fehler der Frequenzen f in Hz. Für die Eigenwerte λ = (2πf)² wird der relative Fehler einzeln vor der Mittelung berechnet. Alle Angaben beziehen sich auf das 3D-Basisnetz. Bei der früheren Netzprüfung änderte sich eine Rangfrequenz durch Verfeinerung um bis zu 0,4977 %. Das begrenzt die Aussage über reale Balken.

![Lernkurven auf dem Haupttest](learning.png)

Alle Kurven verwenden dieselben 384 Haupttestpaare wie im Dezemberlauf. Die Stufen 24 bis 192 mitteln über vier Trainingsauswahlen, 384 über eine. Bei neuronalen Netzen gehen pro Auswahl drei Starts gleichgewichtet ein. GPR und MLP nutzen die jeweils früher gewählte Variante mit Modeninformation. Die Kontrolle ist das PINN mit identischen Eingaben und abgeschaltetem Physikterm.

## Sprungbalken

Fehler in Prozent, MAE in Hz. P95 und Maximum beziehen sich auf Frequenzen. „Alle sechs“ zählt Balken mit höchstens 1 % Fehler auf jedem Rang, „Invers“ zählt Balken mit mindestens einer Rangumkehr, jeweils je Lauf von 384. Die beiden letzten Spalten zeigen die Frequenz-MAPE für je 48 weitere Balken.

| Modell | MAPE f | MAPE λ | P95 | Max. | MAE | Alle sechs | Invers | Eng | Extra |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1D pur | 0,7387 | 1,4831 | 2,3164 | 5,514 | 4,339 | 147,0 | 0,0 | 0,7773 | 0,7864 |
| GPR | 0,0747 | 0,1492 | 0,3127 | 3,446 | 0,638 | 370,0 | 9,0 | 0,1428 | 0,1205 |
| MLP | 0,1759 | 0,3517 | 0,6211 | 3,080 | 1,394 | 349,0 | 6,0 | 0,2849 | 0,2841 |
| DeepONet | 0,1246 | 0,2491 | 0,3932 | 2,783 | 0,967 | 370,7 | 7,0 | 0,1752 | 0,1899 |
| PINN | 0,2314 | 0,4629 | 0,7990 | 3,818 | 1,794 | 334,0 | 7,3 | 0,3390 | 0,3241 |
| Kontrolle | 0,2356 | 0,4712 | 0,8133 | 4,249 | 1,827 | 331,7 | 7,0 | 0,3239 | 0,3727 |

Frequenz-MAPE je Trainingsgröße in Prozent

| N | GPR | MLP | DeepONet | PINN | Kontrolle |
| --- | ---: | ---: | ---: | ---: | ---: |
| 24 | 0,4518 | 0,5789 | 0,5547 | 0,5738 | 0,6147 |
| 48 | 0,2958 | 0,4639 | 0,4867 | 0,5027 | 0,5582 |
| 96 | 0,1885 | 0,3576 | 0,2851 | 0,4161 | 0,5210 |
| 192 | 0,1121 | 0,2532 | 0,1893 | 0,2902 | 0,3788 |
| 384 | 0,0747 | 0,1759 | 0,1246 | 0,2314 | 0,2356 |

## Gleichförmiger Balken

Fehler in Prozent, MAE in Hz. P95 und Maximum beziehen sich auf Frequenzen. „Alle sechs“ zählt Balken mit höchstens 1 % Fehler auf jedem Rang, „Invers“ zählt Balken mit mindestens einer Rangumkehr, jeweils je Lauf von 384. Die beiden letzten Spalten zeigen die Frequenz-MAPE für je 48 weitere Balken.

| Modell | MAPE f | MAPE λ | P95 | Max. | MAE | Alle sechs | Invers | Eng | Extra |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1D pur | 0,6031 | 1,2018 | 1,0463 | 2,363 | 3,840 | 276,0 | 0,0 | 0,6178 | 0,6139 |
| GPR | 0,0052 | 0,0104 | 0,0181 | 0,532 | 0,043 | 384,0 | 2,0 | 0,0222 | 0,0070 |
| MLP | 0,0087 | 0,0174 | 0,0309 | 0,391 | 0,072 | 384,0 | 1,0 | 0,0248 | 0,0151 |
| DeepONet | 0,0081 | 0,0162 | 0,0305 | 0,258 | 0,064 | 384,0 | 0,3 | 0,0215 | 0,0142 |
| PINN | 0,0089 | 0,0178 | 0,0310 | 0,397 | 0,072 | 384,0 | 0,3 | 0,0248 | 0,0147 |
| Kontrolle | 0,0104 | 0,0208 | 0,0356 | 0,460 | 0,085 | 384,0 | 1,7 | 0,0247 | 0,0159 |

Frequenz-MAPE je Trainingsgröße in Prozent

| N | GPR | MLP | DeepONet | PINN | Kontrolle |
| --- | ---: | ---: | ---: | ---: | ---: |
| 24 | 0,0209 | 0,0288 | 0,0184 | 0,0283 | 0,0544 |
| 48 | 0,0104 | 0,0151 | 0,0112 | 0,0153 | 0,0246 |
| 96 | 0,0104 | 0,0133 | 0,0114 | 0,0137 | 0,0172 |
| 192 | 0,0093 | 0,0107 | 0,0101 | 0,0120 | 0,0139 |
| 384 | 0,0052 | 0,0087 | 0,0081 | 0,0089 | 0,0104 |

![Eigenwertfehler nach Rang](ranks.png)

## Unterschiede auf denselben Balken

Eine negative Differenz bedeutet einen kleineren Fehler für das zuerst genannte Modell. Das 95-%-Intervall beruht auf 10.000 geschichteten Wiederholungen mit ganzen Testbalken. Es ist punktweise und setzt die trainierten Modelle als gegeben voraus. Die letzte Spalte zählt die Balken mit kleinerem mittlerem Frequenzfehler für das erste Modell.

| Balken | Differenz | Δ f in Pp. | 95-%-Intervall f | Δ λ in Pp. | 95-%-Intervall λ | Besser (f) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sprungbalken | DeepONet − MLP | -0,05130 | [-0,06107, -0,04173] | -0,10259 | [-0,12217, -0,08351] | 272 / 384 |
| Sprungbalken | PINN − MLP | 0,05552 | [0,04928, 0,06211] | 0,11115 | [0,09867, 0,12434] | 49 / 384 |
| Sprungbalken | DeepONet − GPR | 0,04991 | [0,04273, 0,05706] | 0,09991 | [0,08557, 0,11418] | 46 / 384 |
| Sprungbalken | PINN − GPR | 0,15673 | [0,14484, 0,16906] | 0,31364 | [0,28989, 0,33833] | 6 / 384 |
| Sprungbalken | PINN − Kontrolle | -0,00418 | [-0,01073, 0,00226] | -0,00829 | [-0,02139, 0,00460] | 200 / 384 |
| Gleichförmiger Balken | DeepONet − MLP | -0,00058 | [-0,00138, 0,00010] | -0,00116 | [-0,00277, 0,00020] | 175 / 384 |
| Gleichförmiger Balken | PINN − MLP | 0,00024 | [-0,00002, 0,00051] | 0,00048 | [-0,00005, 0,00101] | 168 / 384 |
| Gleichförmiger Balken | DeepONet − GPR | 0,00289 | [0,00180, 0,00374] | 0,00577 | [0,00359, 0,00748] | 53 / 384 |
| Gleichförmiger Balken | PINN − GPR | 0,00371 | [0,00251, 0,00478] | 0,00741 | [0,00503, 0,00956] | 51 / 384 |
| Gleichförmiger Balken | PINN − Kontrolle | -0,00147 | [-0,00194, -0,00102] | -0,00294 | [-0,00388, -0,00204] | 287 / 384 |

## Neue 3D-Fälle und physikalische Ähnlichkeit

Die 12 neuen Paare mit vier pro Höhenverhältnis-Drittel wurden getrennt von der ursprünglichen Testmatrix berechnet. Sie sind eine kleine Plausibilitätsprobe. Für die Ähnlichkeitsprüfung wurden die 384 Hauptfälle je Modell viermal verändert. Bei proportionaler Vergrößerung aller Längen um 10 % folgt f′ = f/1,1. Eine Erhöhung von E oder ρ um 21 % ergibt 1,1 f bzw. f/1,1. Bei gleichzeitiger Erhöhung von Längen und E bleibt f gleich. Die letzten Spalten zeigen mittlere absolute Abweichungen von diesen Gesetzen in Prozent, jeweils relativ zur skalierten eigenen Vorhersage. Die Änderung kann aus dem Trainingsbereich führen.

| Balken | Modell | 12 neu f | 12 neu λ | Längen | E | ρ | Längen + E |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sprungbalken | GPR | 0,0499 | 0,0998 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Sprungbalken | MLP | 0,1193 | 0,2385 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Sprungbalken | DeepONet | 0,0958 | 0,1916 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Sprungbalken | PINN | 0,1598 | 0,3196 | 0,00050 | 0,00131 | 0,00108 | 0,00145 |
| Sprungbalken | Kontrolle | 0,1589 | 0,3180 | 0,05247 | 0,02987 | 0,02976 | 0,06531 |
| Gleichförmiger Balken | GPR | 0,0032 | 0,0064 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Gleichförmiger Balken | MLP | 0,0060 | 0,0121 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Gleichförmiger Balken | DeepONet | 0,0059 | 0,0118 | 0,00000 | 0,00000 | 0,00000 | 0,00000 |
| Gleichförmiger Balken | PINN | 0,0057 | 0,0114 | 0,00005 | 0,00015 | 0,00014 | 0,00014 |
| Gleichförmiger Balken | Kontrolle | 0,0073 | 0,0145 | 0,00315 | 0,00183 | 0,00195 | 0,00320 |

### Rechenbeispiel mit einem zusätzlichen Sprungbalken

Länge 900 mm, Breite 80 mm, Höhe von 100 auf 60 mm ab 360 mm, E = 140 GPa, ν = 0,30, ρ = 6.000 kg/m³. MATLAB liefert mit `[fHz,lambda] = compareBeamSpectrum()` beide Zielgrößen. Frequenzen in Hz für jeweils ein gespeichertes Modell (Netzstart 42, GPR deterministisch). Dieser Fall ist in keiner Fehlerstatistik enthalten.

| Rang | 3D-FEM | GPR | MLP | DeepONet | PINN |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 94,54 | 94,51 | 94,60 | 94,53 | 94,55 |
| 2 | 101,63 | 101,66 | 101,69 | 101,56 | 101,56 |
| 3 | 437,32 | 437,32 | 438,02 | 438,16 | 437,97 |
| 4 | 477,49 | 477,56 | 477,61 | 477,46 | 477,64 |
| 5 | 951,03 | 952,90 | 951,99 | 950,43 | 951,63 |
| 6 | 1118,69 | 1119,28 | 1118,79 | 1118,31 | 1120,87 |

## Rechenaufwand und Optimierungsbudget

Das Optimierungslimit wurde bei 2040 von 2040 Validierungsfits und 306 von 306 finalen Fits erreicht. Diese Lösungen sind enthalten. Für die Sensitivitätsprüfung wurden bei N = 384 die Gewichte ohne neue Auswahl mit frischer L-BFGS-Historie bis zu insgesamt 2.500 Iterationen weitertrainiert. Davon erreichten 16 von 18 Fits erneut das Limit. Die Ergebnisse sind budgetabhängig und belegen keine vollständige Konvergenz.

| Balken | Modell | Breite | CV % | MAPE 600¹ | Starts min – max | MAPE 2.500¹ | CV s | Fit s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sprungbalken | DeepONet | 24 | 0,1526 | 0,1246 | 0,1221 – 0,1293 | 0,1109 | 14,5 | 0,72 |
| Sprungbalken | PINN | 24 | 0,2647 | 0,2314 | 0,2226 – 0,2358 | 0,2002 | 10,6 | 0,62 |
| Sprungbalken | Kontrolle | 24 | 0,2921 | 0,2356 | 0,2223 – 0,2509 | 0,2255 | 4,4 | 0,40 |
| Gleichförmiger Balken | DeepONet | 12 | 0,0098 | 0,0081 | 0,0080 – 0,0081 | 0,0078 | 14,5 | 0,67 |
| Gleichförmiger Balken | PINN | 24 | 0,0110 | 0,0089 | 0,0088 – 0,0091 | 0,0090 | 10,9 | 0,62 |
| Gleichförmiger Balken | Kontrolle | 24 | 0,0145 | 0,0104 | 0,0100 – 0,0109 | 0,0109 | 4,4 | 0,40 |

¹ Die Spalten 600 und 2.500 zeigen die Frequenz-MAPE in Prozent bei der jeweiligen Iterationsgrenze. Zeiten pro Auswahl und im Mittel je finalem Start während des Trainings. Für die Kontrolle wurde nur die passende Breite geprüft. Die frühere Serie untersuchte mehr Kandidaten und nutzte ein anderes Optimierungsbudget.

Die Einzelzeit umfasst die 1D-Berechnung und die Netzauswertung ab SI-Parametern. Je Verfahren wurde das erste Modell auf einem Rechenthread nach Warmlauf an zwölf Balken je 30-mal gemessen. Angegeben ist der Median der zwölf Mediane in Millisekunden. Die Stapelzeit ist der Median von drei Durchläufen mit 384 Balken.

| Balken | Modell | Einzelfall ms | 384 Balken s |
| --- | ---: | ---: | ---: |
| Sprungbalken | GPR | 1,126 | 0,200 |
| Sprungbalken | MLP | 0,984 | 0,173 |
| Sprungbalken | DeepONet | 0,751 | 0,198 |
| Sprungbalken | PINN | 0,908 | 0,167 |
| Sprungbalken | Kontrolle | 0,688 | 0,185 |
| Gleichförmiger Balken | GPR | 1,265 | 0,207 |
| Gleichförmiger Balken | MLP | 0,828 | 0,186 |
| Gleichförmiger Balken | DeepONet | 1,096 | 0,200 |
| Gleichförmiger Balken | PINN | 0,952 | 0,173 |
| Gleichförmiger Balken | Kontrolle | 0,895 | 0,219 |

## Nachweise

Die 25 archivierten und drei neuen Verfahren stehen in der [Gesamtmatrix](summary.csv). Die Auswertung prüft für sämtliche Einzelmodelle Fall-IDs und alle acht MATLAB-Kennzahlen aus den rohen Hz-Werten. Eigenwertfehler und Rangdiagnosen werden daraus neu berechnet.

[Validierung](validation.csv) · [Auswahl](choices.csv) · [Fitstatus](fit_status.csv) · [Modellprüfsummen](freeze.csv) · [Einzelprognosen](predictions.csv) · [Ränge](by_rank.csv) · [Vergleiche](paired.csv) · [Langes Budget](long_budget.csv) · [Neue FEM-Fälle](fresh.csv) · [Neue Vorhersagen](fresh_predictions.csv) · [Skalierung](similarity.csv) · [Prüfsummen](audit.csv)
