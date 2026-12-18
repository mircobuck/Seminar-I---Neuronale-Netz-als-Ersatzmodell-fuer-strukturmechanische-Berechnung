# Lohnt sich die Vertiefung von DeepONet oder PINN?

**Stand 17.12.2026 · Für sechs Eigenwerte bleibt GPR mit Moden die erste Wahl.** Wenn ein neuronales Verfahren weiter untersucht werden soll, würde ich DeepONet wählen. Der interessanteste Fall ist der Sprungbalken. Für das getestete PINN hat eine größere Parameterstudie bei dieser Zielgröße vorerst niedrige Priorität.

[Messbericht mit Lernkurven](REPORT.md) · [Testmatrix mit allen 28 Varianten](summary.csv) · [Versuchsplan und Beispiel](../../workflows/frequency_neural/README.md) · [Ausgangsstudie](../frequency_v1/REPORT.md)

## Was die Testmatrix zeigt

Je Geometrie wurden 384 Balken zum Trainieren und 384 andere Balken für den Haupttest verwendet. Die Tabelle zeigt mittlere absolute relative Fehler in Prozent über die ersten sechs Ränge. f steht für die Frequenz in Hz, λ für den Eigenwert (2πf)². Die Reihenfolge folgt dem Eigenwertfehler beim Sprungbalken.

| Verfahren mit 1D-Moden | Sprungbalken λ | Sprungbalken f | Gleichförmig λ | Gleichförmig f |
|---|---:|---:|---:|---:|
| GPR | 0,1492 | 0,0747 | 0,0104 | 0,0052 |
| POD-GPR | 0,1929 | 0,0965 | 0,0196 | 0,0098 |
| **DeepONet** | **0,2491** | **0,1246** | **0,0162** | **0,0081** |
| MLP | 0,3517 | 0,1759 | 0,0174 | 0,0087 |
| **Parametrisches PINN** | **0,4629** | **0,2314** | **0,0178** | **0,0089** |
| Gleiches Netz ohne Physikterm | 0,4712 | 0,2356 | 0,0208 | 0,0104 |

**DeepONet erreicht beim Sprungbalken Platz 3 unter 28 Varianten.** Der mittlere Eigenwertfehler ist 29,2 % kleiner als beim bisherigen MLP. Bei 271 von 384 Balken gewinnt DeepONet diesen Vergleich. Die gepaarte Differenz beträgt −0,1026 Prozentpunkte mit einem punktweisen 95-%-Bootstrap-Intervall von −0,1222 bis −0,0835. Gegenüber GPR ist der Fehler um 0,0999 Prozentpunkte höher. DeepONet gewinnt dort bei 46 Balken. Beim gleichförmigen Balken umfasst das Intervall für DeepONet gegenüber MLP die Null.

**Welchen Fehler will man begrenzen?** Am Sprungbalken liegt der größte einzelne Frequenzfehler für DeepONet bei 2,78 %, für GPR bei 3,45 %. Im Mittel bleiben bei beiden rund 370 von 384 Balken auf allen sechs Rängen innerhalb von 1 %. GPR hat das bessere 95. Perzentil mit 0,313 % gegenüber 0,393 %. Der einzelne Maximalwert genügt daher nicht für die Annahme, DeepONet sei bei seltenen Fällen zuverlässiger. Rang sechs verdient besondere Aufmerksamkeit. Hier beträgt der mittlere Eigenwertfehler 0,428 % bei DeepONet und 0,302 % bei GPR.

**Datenbedarf und Aufwand.** Beim Sprungbalken erreicht GPR mit 96 Trainingsfällen etwa den Frequenzfehler von DeepONet mit 192 (0,1885 % bzw. 0,1893 %). Bei 192 Fällen erreicht GPR 0,1121 % und liegt damit bereits unter DeepONet mit 384 Fällen und kurzem Training. Beim gleichförmigen Balken mit nur 24 Trainingsfällen fällt der Vergleich zugunsten von DeepONet aus (0,0184 % gegenüber 0,0209 %). Die Vorhersage für 384 Sprungbalken einschließlich 1D-Lösung dauert bei DeepONet und GPR jeweils etwa 0,20 Sekunden. Die Messung belegt keinen entscheidenden Vorteil im Stapelbetrieb.

## Was der Physikterm leistet

Das parametrische PINN bestraft Abweichungen von den Skalierungsgesetzen für Länge, E-Modul und Dichte über Ableitungen im Parameterraum. Das Kontrollnetz hat dieselben Eingaben, dieselbe Breite und dieselben Starts. Bei um 10 % vergrößerten Abmessungen und gleichzeitig um 21 % erhöhtem E-Modul müssen die Frequenzen unverändert bleiben. Die mittlere Abweichung am Sprungbalken sinkt durch den Physikterm von 0,06531 % auf 0,00145 %. Im dimensionslosen MLP, in GPR und im DeepONet folgt die Invarianz bereits aus den Eingaben und der 1D-Skalierung.

Für die **Eigenwertgenauigkeit** fällt der Unterschied zur Kontrolle kleiner aus. Im Hauptlauf beträgt er −0,0083 Prozentpunkte mit einem Intervall von −0,0214 bis +0,0046. Das lässt die Richtung offen. Mit längerem Training verbessert sich der Frequenzfehler des PINN auf 0,2002 % gegenüber 0,2255 % für die Kontrolle. Das bisherige MLP erreicht 0,1759 %. Über ein PINN, das räumliche Eigenformen und das vollständige Gleichgewicht der 3D-Elastizität lernt, sagt dieser Versuch nichts aus.

## Wie belastbar ist das Ergebnis?

- **Bekannte Fälle.** Die Erweiterung verwendet dieselben Haupt- und Diagnosetests wie die Studie vom 13.12. Die Auswahl der Breiten nutzte ausschließlich die vier Trainingsfolds. Bei den zwölf zusätzlich gezogenen Sprungbalken bleibt die Reihenfolge mit Eigenwertfehlern von 0,0998 % für GPR, 0,1916 % für DeepONet, 0,2385 % für MLP und 0,3196 % für PINN erhalten. Diese Stichprobe ist klein.
- **Optimierung.** Alle 306 Hauptfits erreichten die Grenze von 600 Iterationen. Bei 384 Trainingsfällen und bis zu 2.500 Iterationen sinkt die Frequenz-MAPE von DeepONet am Sprungbalken auf 0,1109 %. Die Rangfolge der vier Hauptverfahren bleibt dort erhalten. 16 von 18 Fortsetzungen erreichten erneut das Limit. Die Zahlen beschreiben die geprüften Rechenbudgets.
- **Referenz.** Die 3D-FEM des Basisnetzes ist der Vergleichsmaßstab. Eine frühere Verfeinerungsprobe änderte eine Frequenz um bis zu 0,4977 %. Eine kleine Abweichung vom Basisnetz ist kein Nachweis einer ebenso kleinen Abweichung vom realen Bauteil.
- **Übertragbarkeit.** DeepONet hat hier sechs diskrete Abfragepositionen. Die Ergebnisse gelten für die festgelegten Geometrien und Rangfrequenzen. Aussagen über Modenformen oder weitere Ränge erfordern neue Zielgrößen.

## Sinnvoller Folgeversuch

Die offene Frage ist, ob der Vorteil von DeepONet gegenüber MLP durch die gemeinsame Basis oder die rangweise Modeninformation entsteht. Dafür bei 96 und 384 Sprungbalken ein MLP mit denselben lokalen Modenkennungen, DeepONet und GPR vergleichen. Für beide Netze denselben Optimierungsaufwand vorsehen und die Modellwahl vor neuen 3D-Fällen abschließen. Für einen Versuch mit räumlichen Eigenformen wären die 3D-Eigenvektoren, Randbedingungen und eine Behandlung der Normierung und Orthogonalität vorzusehen.

Zum direkten Ausprobieren in MATLAB im Ordner `Code v2` liefert `[fHz,lambda] = compareBeamSpectrum()` die sechs Frequenzen und Eigenwerte je Modell. [Der Versuchsplan](../../workflows/frequency_neural/README.md) enthält den Aufruf für eigene Parameter und einen frischen FEM-Vergleich.
