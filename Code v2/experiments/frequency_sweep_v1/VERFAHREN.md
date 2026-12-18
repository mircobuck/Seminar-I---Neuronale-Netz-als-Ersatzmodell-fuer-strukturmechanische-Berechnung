# Wie viel Netz braucht der Balken?

[Vergleich der sieben Verfahren](REPORT.md) · [Versuchsplan und Reproduktion](../../workflows/frequency_sweep/README.md) · [Alle Kandidaten](cv_results.csv) · [Paarweise Faktorvergleiche](factor_effects.csv)

Vier getrennte Suchen mit je 384 Trainingsbalken umfassen 555 Konfigurationen. 38 davon wurden mit drei Starts und dem längeren Budget geprüft. Einschließlich der kleineren Trainingsmengen liefen 8.820 Validierungsfits und 306 abschließende Fits.

Die folgenden Fehler stammen ausschließlich aus der vierfachen Kreuzvalidierung. Kleinere Werte sind besser. Die Tiefenangabe zählt beim DeepONet die versteckten Schichten des Branch-Netzes. Sein Trunk bleibt bei tanh.

![Tiefe und Aktivierung](depth.png)

Jeder Punkt fasst sechs Kombinationen aus Breite und Optimierer zusammen. Die vier Diagramme haben unterschiedliche Skalen. Die Ranglisten darunter vergleichen einzelne Modelle und können daher von diesem typischen Verlauf abweichen.

## Sprungbalken · DeepONet

Gewählt wurde **5 × 64 · SiLU** mit L-BFGS und p = 8, lokale Abfrage, L2 = 0,001. Die Frequenz-MAPE beträgt 0,0815 %, das P95 0,3004 % und die Eigenwert-MAPE 0,1631 %.

Im vollständigen Raster lag der niedrigste Median bei Tiefe 3 (0,1209 %). Bei sonst gleichen Einstellungen waren 64 Neuronen in 12 von 45 Vergleichen genauer als 32. Netze mit fünf Schichten schlugen das jeweilige Einschichtnetz in 18 von 18 Vergleichen.

| Tiefe | Median (%) | Bestwert (%) | Siege gegen Tiefe 1 |
| --- | ---: | ---: | ---: |
| 1 | 0,1980 | 0,1506 | – |
| 2 | 0,1382 | 0,1152 | 18/18 |
| 3 | 0,1209 | 0,0977 | 18/18 |
| 4 | 0,1264 | 0,0908 | 18/18 |
| 5 | 0,1239 | 0,0946 | 18/18 |

Die Aktivierungen und Optimierer werden jeweils bei identischer Tiefe, Breite und identischer Einstellung des übrigen Faktors verglichen. Δ ist die mediane gepaarte Differenz in Prozentpunkten.

| Faktor | Referenz | Median (%) | Δ | Siege |
| --- | ---: | ---: | ---: | ---: |
| SiLU | tanh | 0,1151 | -0,01664 | 24/30 |
| Softplus | tanh | 0,1450 | 0,02087 | 8/30 |
| tanh | tanh | 0,1350 | 0,00000 | – |
| Adam | L-BFGS | 0,1530 | 0,03082 | 3/30 |
| Adam → L-BFGS | L-BFGS | 0,1290 | 0,00419 | 9/30 |
| L-BFGS | L-BFGS | 0,1245 | 0,00000 | – |

### Finale mit 11 Kandidaten

Die Spalte „600“ beruht auf Start 42. „2.500“ mittelt über 42, 43 und 44. Beide Spalten sind Frequenzfehler in %. Die Spanne umfasst die drei Startmittel. Die letzte Spalte zeigt Sekunden je Validierungsfit bei paralleler Ausführung.

| ID | Netz | Optimierer | Parameter | 600 | 2.500 | Spanne | s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 109 | 5 × 64 · SiLU | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0946 | 0,0815 | 0,0800–0,0846 | 39,40 |
| 125 | 4 × 32 · SiLU | L-BFGS | p = 32, lokale Abfrage, L2 = 0,001 | 0,0913 | 0,0827 | 0,0815–0,0836 | 18,53 |
| 119 | 4 × 96 · SiLU | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0907 | 0,0854 | 0,0822–0,0886 | 57,31 |
| 102 | 5 × 32 · SiLU | Adam → L-BFGS (0,010) | p = 8, lokale Abfrage, L2 = 0,001 | 0,0987 | 0,0885 | 0,0857–0,0900 | 13,11 |
| 82 | 4 × 32 · SiLU | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0908 | 0,0890 | 0,0865–0,0937 | 12,49 |
| 101 | 5 × 32 · SiLU | Adam (0,010) | p = 8, lokale Abfrage, L2 = 0,001 | 0,1079 | 0,0941 | 0,0935–0,0948 | 9,68 |
| 67 | 3 × 32 · Softplus | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,1136 | 0,0964 | 0,0924–0,0992 | 12,90 |
| 115 | 4 × 32 · SiLU | L-BFGS | p = 8, lokale Abfrage, L2 = 0,00001 | 0,0955 | 0,1038 | 0,0954–0,1137 | 11,91 |
| 79 | 4 × 32 · tanh | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,1107 | 0,1078 | 0,1071–0,1087 | 12,32 |
| 1 | 1 × 24 · tanh | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,1506 | 0,1353 | 0,1324–0,1369 | 4,49 |
| 136 | 1 × 32 · tanh | L-BFGS | p = 16, lokale Abfrage, L2 = 0,001 | 0,1446 | 0,1381 | 0,1357–0,1425 | 7,22 |

## Sprungbalken · PINN

Gewählt wurde **5 × 128 · SiLU** mit Adam → L-BFGS und β = 10, L2 = 0,001. Die Frequenz-MAPE beträgt 0,1177 %, das P95 0,5011 % und die Eigenwert-MAPE 0,2355 %.

Im vollständigen Raster lag der niedrigste Median bei Tiefe 4 (0,1556 %). Bei sonst gleichen Einstellungen waren 64 Neuronen in 36 von 45 Vergleichen genauer als 32. Netze mit fünf Schichten schlugen das jeweilige Einschichtnetz in 18 von 18 Vergleichen.

| Tiefe | Median (%) | Bestwert (%) | Siege gegen Tiefe 1 |
| --- | ---: | ---: | ---: |
| 1 | 0,2576 | 0,2237 | – |
| 2 | 0,1861 | 0,1639 | 18/18 |
| 3 | 0,1632 | 0,1366 | 18/18 |
| 4 | 0,1556 | 0,1255 | 18/18 |
| 5 | 0,1588 | 0,1198 | 18/18 |

Die Aktivierungen und Optimierer werden jeweils bei identischer Tiefe, Breite und identischer Einstellung des übrigen Faktors verglichen. Δ ist die mediane gepaarte Differenz in Prozentpunkten.

| Faktor | Referenz | Median (%) | Δ | Siege |
| --- | ---: | ---: | ---: | ---: |
| SiLU | tanh | 0,1459 | -0,01968 | 24/30 |
| Softplus | tanh | 0,1756 | 0,00465 | 9/30 |
| tanh | tanh | 0,1771 | 0,00000 | – |
| Adam | L-BFGS | 0,1817 | 0,01722 | 5/30 |
| Adam → L-BFGS | L-BFGS | 0,1651 | -0,00214 | 16/30 |
| L-BFGS | L-BFGS | 0,1685 | 0,00000 | – |

### Finale mit 11 Kandidaten

Die Spalte „600“ beruht auf Start 42. „2.500“ mittelt über 42, 43 und 44. Beide Spalten sind Frequenzfehler in %. Die Spanne umfasst die drei Startmittel. Die letzte Spalte zeigt Sekunden je Validierungsfit bei paralleler Ausführung.

| ID | Netz | Optimierer | Parameter | 600 | 2.500 | Spanne | s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 120 | 5 × 128 · SiLU | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,1161 | 0,1177 | 0,1141–0,1197 | 222,28 |
| 125 | 5 × 64 · SiLU | Adam → L-BFGS (0,010) | β = 1, L2 = 0,001 | 0,1210 | 0,1190 | 0,1175–0,1208 | 72,84 |
| 127 | 5 × 64 · SiLU | Adam → L-BFGS (0,010) | β = 1, L2 = 0,0001 | 0,1218 | 0,1202 | 0,1187–0,1222 | 73,25 |
| 119 | 5 × 96 · SiLU | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,1208 | 0,1205 | 0,1146–0,1255 | 133,08 |
| 111 | 5 × 64 · SiLU | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,1198 | 0,1207 | 0,1167–0,1269 | 74,14 |
| 91 | 4 × 64 · SiLU | L-BFGS | β = 10, L2 = 0,001 | 0,1288 | 0,1252 | 0,1215–0,1279 | 61,89 |
| 96 | 4 × 64 · Softplus | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,1469 | 0,1256 | 0,1217–0,1297 | 61,84 |
| 110 | 5 × 64 · SiLU | Adam (0,010) | β = 10, L2 = 0,001 | 0,1288 | 0,1286 | 0,1162–0,1410 | 54,77 |
| 106 | 5 × 64 · tanh | L-BFGS | β = 10, L2 = 0,001 | 0,1455 | 0,1517 | 0,1481–0,1549 | 78,08 |
| 132 | 1 × 96 · tanh | Adam → L-BFGS (0,003) | β = 10, L2 = 0,001 | 0,2208 | 0,2124 | 0,2059–0,2174 | 14,24 |
| 1 | 1 × 24 · tanh | L-BFGS | β = 10, L2 = 0,001 | 0,2791 | 0,2405 | 0,2369–0,2437 | 4,34 |

## Gleichförmiger Balken · DeepONet

Gewählt wurde **3 × 32 · SiLU** mit Adam → L-BFGS und p = 8, lokale Abfrage, L2 = 0,0001. Die Frequenz-MAPE beträgt 0,0071 %, das P95 0,0172 % und die Eigenwert-MAPE 0,0142 %.

Im vollständigen Raster lag der niedrigste Median bei Tiefe 2 (0,0092 %). Bei sonst gleichen Einstellungen waren 64 Neuronen in 21 von 45 Vergleichen genauer als 32. Netze mit fünf Schichten schlugen das jeweilige Einschichtnetz in 3 von 18 Vergleichen.

| Tiefe | Median (%) | Bestwert (%) | Siege gegen Tiefe 1 |
| --- | ---: | ---: | ---: |
| 1 | 0,0097 | 0,0082 | – |
| 2 | 0,0092 | 0,0083 | 11/18 |
| 3 | 0,0100 | 0,0077 | 10/18 |
| 4 | 0,0102 | 0,0082 | 5/18 |
| 5 | 0,0109 | 0,0090 | 3/18 |

Die Aktivierungen und Optimierer werden jeweils bei identischer Tiefe, Breite und identischer Einstellung des übrigen Faktors verglichen. Δ ist die mediane gepaarte Differenz in Prozentpunkten.

| Faktor | Referenz | Median (%) | Δ | Siege |
| --- | ---: | ---: | ---: | ---: |
| SiLU | tanh | 0,0087 | -0,00179 | 29/30 |
| Softplus | tanh | 0,0102 | -0,00041 | 18/30 |
| tanh | tanh | 0,0106 | 0,00000 | – |
| Adam | L-BFGS | 0,0106 | 0,00052 | 6/30 |
| Adam → L-BFGS | L-BFGS | 0,0098 | -0,00010 | 18/30 |
| L-BFGS | L-BFGS | 0,0097 | 0,00000 | – |

### Finale mit 9 Kandidaten

Die Spalte „600“ beruht auf Start 42. „2.500“ mittelt über 42, 43 und 44. Beide Spalten sind Frequenzfehler in %. Die Spanne umfasst die drei Startmittel. Die letzte Spalte zeigt Sekunden je Validierungsfit bei paralleler Ausführung.

| ID | Netz | Optimierer | Parameter | 600 | 2.500 | Spanne | s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 116 | 3 × 32 · SiLU | Adam → L-BFGS (0,010) | p = 8, lokale Abfrage, L2 = 0,0001 | 0,0073 | 0,0071 | 0,0058–0,0082 | 9,94 |
| 115 | 3 × 32 · SiLU | Adam → L-BFGS (0,010) | p = 8, lokale Abfrage, L2 = 0,00001 | 0,0074 | 0,0074 | 0,0066–0,0085 | 9,77 |
| 75 | 3 × 64 · SiLU | Adam → L-BFGS (0,010) | p = 8, lokale Abfrage, L2 = 0,001 | 0,0078 | 0,0076 | 0,0072–0,0079 | 17,98 |
| 66 | 3 × 32 · SiLU | Adam → L-BFGS (0,010) | p = 8, lokale Abfrage, L2 = 0,001 | 0,0077 | 0,0077 | 0,0073–0,0079 | 9,15 |
| 83 | 4 × 32 · SiLU | Adam (0,010) | p = 8, lokale Abfrage, L2 = 0,001 | 0,0082 | 0,0082 | 0,0072–0,0092 | 8,16 |
| 61 | 3 × 32 · tanh | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0093 | 0,0083 | 0,0080–0,0086 | 10,36 |
| 132 | 1 × 96 · SiLU | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0079 | 0,0086 | 0,0083–0,0089 | 7,00 |
| 49 | 2 × 32 · Softplus | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0088 | 0,0088 | 0,0080–0,0095 | 9,40 |
| 1 | 1 × 24 · tanh | L-BFGS | p = 8, lokale Abfrage, L2 = 0,001 | 0,0108 | 0,0105 | 0,0104–0,0105 | 4,14 |

## Gleichförmiger Balken · PINN

Gewählt wurde **2 × 48 · tanh** mit L-BFGS und β = 1, L2 = 0,0001. Die Frequenz-MAPE beträgt 0,0077 %, das P95 0,0223 % und die Eigenwert-MAPE 0,0155 %.

Im vollständigen Raster lag der niedrigste Median bei Tiefe 2 (0,0100 %). Bei sonst gleichen Einstellungen waren 64 Neuronen in 24 von 45 Vergleichen genauer als 32. Netze mit fünf Schichten schlugen das jeweilige Einschichtnetz in 1 von 18 Vergleichen.

| Tiefe | Median (%) | Bestwert (%) | Siege gegen Tiefe 1 |
| --- | ---: | ---: | ---: |
| 1 | 0,0103 | 0,0093 | – |
| 2 | 0,0100 | 0,0093 | 11/18 |
| 3 | 0,0106 | 0,0095 | 4/18 |
| 4 | 0,0117 | 0,0094 | 3/18 |
| 5 | 0,0119 | 0,0096 | 1/18 |

Die Aktivierungen und Optimierer werden jeweils bei identischer Tiefe, Breite und identischer Einstellung des übrigen Faktors verglichen. Δ ist die mediane gepaarte Differenz in Prozentpunkten.

| Faktor | Referenz | Median (%) | Δ | Siege |
| --- | ---: | ---: | ---: | ---: |
| SiLU | tanh | 0,0099 | -0,00107 | 27/30 |
| Softplus | tanh | 0,0116 | 0,00033 | 13/30 |
| tanh | tanh | 0,0110 | 0,00000 | – |
| Adam | L-BFGS | 0,0119 | 0,00133 | 5/30 |
| Adam → L-BFGS | L-BFGS | 0,0104 | -0,00003 | 16/30 |
| L-BFGS | L-BFGS | 0,0105 | 0,00000 | – |

### Finale mit 7 Kandidaten

Die Spalte „600“ beruht auf Start 42. „2.500“ mittelt über 42, 43 und 44. Beide Spalten sind Frequenzfehler in %. Die Spanne umfasst die drei Startmittel. Die letzte Spalte zeigt Sekunden je Validierungsfit bei paralleler Ausführung.

| ID | Netz | Optimierer | Parameter | 600 | 2.500 | Spanne | s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 24 | 2 × 48 · tanh | L-BFGS | β = 1, L2 = 0,0001 | 0,0091 | 0,0077 | 0,0075–0,0081 | 17,53 |
| 119 | 2 × 96 · tanh | L-BFGS | β = 1, L2 = 0,0001 | 0,0081 | 0,0078 | 0,0071–0,0082 | 44,86 |
| 56 | 2 × 64 · SiLU | Adam (0,010) | β = 10, L2 = 0,001 | 0,0093 | 0,0091 | 0,0090–0,0093 | 19,05 |
| 39 | 1 × 64 · SiLU | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,0093 | 0,0095 | 0,0095–0,0096 | 9,11 |
| 60 | 2 × 64 · Softplus | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,0096 | 0,0095 | 0,0094–0,0096 | 26,42 |
| 132 | 1 × 128 · SiLU | Adam → L-BFGS (0,010) | β = 10, L2 = 0,001 | 0,0092 | 0,0096 | 0,0095–0,0096 | 19,50 |
| 1 | 1 × 24 · tanh | L-BFGS | β = 10, L2 = 0,001 | 0,0110 | 0,0114 | 0,0112–0,0116 | 4,31 |

## Einordnung

Von 306 abschließenden Trainingsläufen erreichten 306 die vorgegebene Schrittzahl. Adam läuft eine feste Anzahl von Schritten. Bei L-BFGS und dem Hybrid bedeutet das Erreichen des Limits, dass ein längeres Training die Rangfolge noch verändern könnte. Die Studie vergleicht feste Rechenbudgets.

Ein Sieg zählt nur bei kleinerem Fehler. Die 90 Rastervarianten pro Reihe sind vollständig gekreuzt. Sie nutzen dieselben vier Folds, eine Initialisierung und 600 Schritte als Obergrenze. Die übrigen Kandidaten untersuchen gezielt Breite, Regularisierung, Physikgewicht oder Basis. Sie fließen nur in die Modellauswahl ein. Die beobachteten Unterschiede sind deskriptiv.

Die Vorrunde und das Finale teilen sich Folds und einen Start. Ein Unterschied zwischen den Spalten 600 und 2.500 kann auch an der Initialisierung liegen. Die Auswahl aus vielen Versuchen kann den besten Validierungsfehler zu günstig erscheinen lassen. Für die Entscheidung zählen deshalb die gesondert ausgewerteten Balken.

[Einzelne Fits](validation.csv) · [Gewinner je Auswahl](choices.csv) · [Finale Trainingsläufe](fit_status.csv)
