# Sieben Ersatzmodelle für die ersten sechs Eigenfrequenzen

**[Bestätigung auf neuen, separat ausgewerteten Balkenpaaren](BESTAETIGUNG.md)** · Die folgenden Zahlen beziehen sich auf den bisherigen Haupttest.

**Top 3 bei gleicher Gewichtung der beiden Geometrien**  
DeepONet · GPR · PINN

**Sprungbalken**  
DeepONet · GPR · PINN

**Gleichförmiger Balken**  
DeepONet · GPR · PINN

[Architekturen und Optimierung](VERFAHREN.md) · [Vorversuch](../frequency_neural_v1/REPORT.md) · [Ausgangsstudie](../frequency_v1/REPORT.md)

Die Rangfolge beruht auf der mittleren absoluten relativen Abweichung der sechs Frequenzen von der 3D-FEM bei jeweils 384 Trainingsbalken. Die Modellwahl erfolgte auf Trainingsfolds. Die 384 Haupttestpaare waren aus der früheren Studie bekannt. Die Ergebnisse sind explorativ.

![Frequenzfehler je Geometrie im Haupttest](ranking.png)

## Wie stabil ist die gemeinsame Auswahl?

Je Geometrie entscheidet die kleinere Frequenz-MAPE, bei Gleichstand das kleinere P95. Für die gemeinsame Liste zählt der Mittelwert beider Plätze. Bei gleichem Mittelrang hat das Modell mit dem kleineren Fehler am Sprungbalken Vorrang. Die letzte Spalte zeigt, wie häufig das Verfahren bei Wiederholungen mit neu gezogenen Testpaaren unter die ersten drei kommt. Sie misst die Empfindlichkeit gegenüber der Zusammensetzung des Tests.

| Platz und Verfahren | Gleichförmig | Mit Sprung | Mittelrang | Top 3 im Bootstrap |
| --- | ---: | ---: | ---: | ---: |
| 1. DeepONet | 1 | 1 | 1,0 | 100,0 % |
| 2. GPR | 2 | 2 | 2,0 | 100,0 % |
| 3. PINN | 3 | 3 | 3,0 | 99,5 % |
| 4. MLP | 4 | 5 | 4,5 | 0,0 % |
| 5. POD-GPR | 6 | 4 | 5,0 | 0,5 % |
| 6. RBF | 5 | 7 | 6,0 | 0,0 % |
| 7. POD-MLP | 7 | 6 | 6,5 | 0,0 % |

**Nach Kreuzvalidierung** ergibt dieselbe Rangregel für die ausgewählten Modelle DeepONet · GPR · PINN. Diese Folds dienten zugleich der Auswahl der Hyperparameter.

**Wenn die Fehlerhöhe zählt**, ergibt sich DeepONet · GPR · PINN. Hier wird die MAPE je Geometrie durch die MAPE der reinen 1D-Rechnung geteilt. Der kleinere Mittelwert der beiden Quotienten gewinnt. Diese Regel berücksichtigt auch die Größe der Abstände zwischen den Modellen.

## Genauigkeit bei 384 Trainingsbalken

Relative Fehler in %. P95 und Maximum beziehen sich auf Frequenzen. „Alle sechs“ zählt Balken mit höchstens 1 % Fehler auf jedem Rang, „Invers“ Balken mit mindestens einer Rangumkehr. Die beiden Zusatztests mit je 48 Paaren untersuchen enge Frequenzabstände und Extrapolation. Ihre Frequenz-MAPE geht separat in „Eng“ und „Extra“ ein. Die beiden Kontrollen am Tabellenende bleiben außerhalb der Rangliste.

### Sprungbalken

| Modell | MAPE f | MAPE λ | P95 | Max. | MAE Hz | Alle sechs | Invers | Eng | Extra |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| DeepONet | 0,0601 | 0,1203 | 0,1956 | 3,461 | 0,490 | 377,3 | 8,0 | 0,1244 | 0,1054 |
| GPR | 0,0747 | 0,1492 | 0,3127 | 3,446 | 0,638 | 370,0 | 9,0 | 0,1428 | 0,1205 |
| PINN | 0,0928 | 0,1856 | 0,3579 | 4,362 | 0,784 | 366,0 | 6,3 | 0,1818 | 0,1708 |
| POD-GPR | 0,0965 | 0,1929 | 0,3607 | 3,598 | 0,739 | 370,0 | 7,0 | 0,1834 | 0,1534 |
| MLP | 0,1759 | 0,3517 | 0,6211 | 3,080 | 1,394 | 349,0 | 6,0 | 0,2849 | 0,2841 |
| POD-MLP | 0,2158 | 0,4315 | 0,7527 | 3,502 | 1,609 | 339,7 | 8,0 | 0,3355 | 0,3583 |
| RBF | 0,2419 | 0,4839 | 0,9684 | 3,270 | 1,869 | 309,0 | 6,0 | 0,3677 | 0,3397 |
| PINN mit β = 0 | 0,1113 | 0,2226 | 0,4622 | 3,347 | 0,955 | 358,3 | 6,0 | 0,2015 | 0,2022 |
| 1D pur | 0,7387 | 1,4831 | 2,3164 | 5,514 | 4,339 | 147,0 | 0,0 | 0,7773 | 0,7864 |

Platz 3 (PINN) liegt um 0,00369 Prozentpunkte vor Platz 4 (POD-GPR). Das gepaarte 95-%-Intervall der Differenz liegt zwischen -0,00333 und 0,01082 Prozentpunkten. Es schließt null ein.

Der größte mittlere Frequenzfehler liegt für PINN bei Rang 6 (0,1855 %) und für DeepONet bei Rang 6 (0,1162 %).

### Gleichförmiger Balken

| Modell | MAPE f | MAPE λ | P95 | Max. | MAE Hz | Alle sechs | Invers | Eng | Extra |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| DeepONet | 0,0046 | 0,0092 | 0,0125 | 0,451 | 0,037 | 384,0 | 2,0 | 0,0248 | 0,0069 |
| GPR | 0,0052 | 0,0104 | 0,0181 | 0,532 | 0,043 | 384,0 | 2,0 | 0,0222 | 0,0070 |
| PINN | 0,0056 | 0,0112 | 0,0156 | 0,613 | 0,046 | 384,0 | 2,0 | 0,0234 | 0,0082 |
| MLP | 0,0087 | 0,0174 | 0,0309 | 0,391 | 0,072 | 384,0 | 1,0 | 0,0248 | 0,0151 |
| RBF | 0,0095 | 0,0189 | 0,0354 | 0,383 | 0,073 | 384,0 | 2,0 | 0,0261 | 0,0156 |
| POD-GPR | 0,0098 | 0,0196 | 0,0372 | 0,577 | 0,072 | 384,0 | 2,0 | 0,0299 | 0,0180 |
| POD-MLP | 0,0102 | 0,0204 | 0,0372 | 0,353 | 0,081 | 384,0 | 1,0 | 0,0272 | 0,0196 |
| PINN mit β = 0 | 0,0104 | 0,0208 | 0,0398 | 0,584 | 0,090 | 384,0 | 1,3 | 0,0196 | 0,0145 |
| 1D pur | 0,6031 | 1,2018 | 1,0463 | 2,363 | 3,840 | 276,0 | 0,0 | 0,6178 | 0,6139 |

Platz 3 (PINN) liegt um 0,00309 Prozentpunkte vor Platz 4 (MLP). Das gepaarte 95-%-Intervall der Differenz liegt zwischen 0,00206 und 0,00391 Prozentpunkten.

Der größte mittlere Frequenzfehler liegt für PINN bei Rang 5 (0,0119 %) und für DeepONet bei Rang 5 (0,0089 %).

## Was bringen die neuen Einstellungen und der Physikterm?

Der Vorversuch verwendete eine versteckte Schicht und maximal 600 L-BFGS-Schritte. Der Vergleich umfasst alle Änderungen am Training einschließlich des Rechenbudgets. Die Kontrolle β = 0 schaltet den Physikterm bei sonst gleicher PINN-Konfiguration ab. Die ersten beiden Messwerte sind Frequenz-MAPE in %. Negative Differenzen sprechen für das neue Modell. Die letzte Spalte zählt die Testbalken mit kleinerem Fehler nach Mittelung über die sechs Ränge und drei Starts.

| Balken | Vergleich | Referenz | Neu | Starts min–max | Δ in Pp. | 95-%-Intervall in Pp. | Besser von 384 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Gleichförmiger Balken | DeepONet − Vorversuch | 0,0081 | 0,0046 | 0,0043–0,0051 | -0,00352 | [-0,00419, -0,00276] | 351 |
| Gleichförmiger Balken | PINN − Vorversuch | 0,0089 | 0,0056 | 0,0055–0,0057 | -0,00333 | [-0,00419, -0,00225] | 355 |
| Gleichförmiger Balken | PINN − β = 0 | 0,0104 | 0,0056 | 0,0055–0,0057 | -0,00481 | [-0,00636, -0,00329] | 320 |
| Sprungbalken | DeepONet − Vorversuch | 0,1246 | 0,0601 | 0,0588–0,0616 | -0,06444 | [-0,06994, -0,05920] | 369 |
| Sprungbalken | PINN − Vorversuch | 0,2314 | 0,0928 | 0,0899–0,0953 | -0,13860 | [-0,14834, -0,12935] | 380 |
| Sprungbalken | PINN − β = 0 | 0,1113 | 0,0928 | 0,0899–0,0953 | -0,01851 | [-0,02444, -0,01274] | 269 |

**Vergleich mit längerem Training.** Die [Fortsetzung des Vorversuchs](../frequency_neural_v1/long_budget.csv) nutzte nach 600 Schritten einen L-BFGS-Neustart und insgesamt bis zu 2.500 Iterationen. Gegenüber diesen weitertrainierten Modellen ändert sich die Frequenz-MAPE wie folgt. Gleiche Schrittzahlen können je nach Optimierer und Architektur unterschiedlich viel Rechenzeit erfordern.

- **Gleichförmiger Balken** · DeepONet von 0,0078 auf 0,0046 % (-41,5 % relativ), PINN von 0,0090 auf 0,0056 % (-37,6 % relativ)
- **Sprungbalken** · DeepONet von 0,1109 auf 0,0601 % (-45,8 % relativ), PINN von 0,2002 auf 0,0928 % (-53,6 % relativ)

### Hält das Netz die physikalischen Skalierungsgesetze ein?

Das parametrische PINN bestraft eine Abhängigkeit der gelernten Korrektur von Länge, E-Modul und Dichte bei geometrischer Ähnlichkeit. DeepONet bekommt bereits dimensionslose Profile. Bei der Prüfung bleibt das Profil konstant. Um 10 % größere Abmessungen teilen alle Frequenzen durch 1,1. Ein um 21 % größerer E-Modul multipliziert sie mit 1,1 und eine um 21 % höhere Dichte teilt sie durch 1,1. Bei gleichzeitiger Änderung von Abmessungen und E-Modul bleibt die Frequenz gleich.

Die Tabelle zeigt die [mittlere absolute relative Abweichung](scaling.csv) in % von der jeweils skalierten eigenen Modellvorhersage für die Haupttestbalken. Die 1D-Frequenzen werden dabei analytisch skaliert. Kleine Werte zeigen, dass die gelernte Korrektur konstant bleibt. Die Genauigkeit gegenüber der 3D-FEM wird separat gemessen.

| Balken | Modell | Längen | E-Modul | Dichte | Längen und E-Modul |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gleichförmiger Balken | PINN | 0,00016 | 0,00032 | 0,00051 | 0,00034 |
| Gleichförmiger Balken | PINN mit β = 0 | 0,00521 | 0,00575 | 0,00363 | 0,00799 |
| Gleichförmiger Balken | DeepONet | < 0,00001 | < 0,00001 | < 0,00001 | < 0,00001 |
| Sprungbalken | PINN | 0,00014 | 0,00024 | 0,00023 | 0,00028 |
| Sprungbalken | PINN mit β = 0 | 0,02164 | 0,01880 | 0,01458 | 0,02752 |
| Sprungbalken | DeepONet | < 0,00001 | < 0,00001 | < 0,00001 | < 0,00001 |

## Datenbedarf

![Fehler nach Trainingsgröße](learning.png)

Jede Spalte verwendet dieselben 384 Haupttestpaare. Für N = 24 bis 192 zählen jeweils vier Auswahlen, für N = 384 eine. Die kleineren Trainingsgrößen haben einen eigenen Suchraum. Ein Sprung zu N = 384 erfasst daher auch Änderungen der Modellauswahl.

## Vergleichsgrundlage und Grenzen

- Die fünf historischen Verfahren verwenden die archivierten Prognosen aus der Variante mit Modeninformation. Diese lieferte bei N = 384 in allen zehn Fällen die kleinste Validierungs-MAPE der vier Eingabevarianten. Alle sieben Verfahren nutzen die 1D-Rechnung. Suchräume und Rechenbudgets sind unterschiedlich.
- Die Ränge bleiben unverändert. Für λ = (2πf)² wird der relative Fehler einzeln vor der Mittelung berechnet. P95 bezeichnet den sortierten Wert an Position ⌈0,95 n⌉. Die Kennzahlen werden je Lauf berechnet und dann gemittelt, das Maximum gilt über alle Läufe. Neuronale Modelle nutzen die Starts 42, 43 und 44. GPR, POD-GPR und RBF sind deterministisch.
- Der Bootstrap zieht 10.000-mal je 128 ganze Paare mit Zurücklegen aus jedem Drittel des Höhenverhältnisses (Start 20261213). Die punktweisen Intervalle gelten bei festen Modellen und berücksichtigen weder die Auswahl der aufgeführten Vergleiche noch neue Trainingsdaten.
- Die 3D-FEM auf dem Basisnetz ist die Referenz. Die frühere Netzverfeinerung änderte eine Rangfrequenz um bis zu 0,4977 %. Eine gleich große Genauigkeit am realen Bauteil lässt sich aus dieser Studie allein nicht ableiten.

[Rangliste](ranking.csv) · [Kennzahlen](summary.csv) · [Einzelränge](by_rank.csv) · [Untergruppen](subgroups.csv) · [Gepaarte Differenzen B − A](paired.csv) · [Trainingsauswahl](choices.csv) · [Einzelprognosen](predictions.csv)
