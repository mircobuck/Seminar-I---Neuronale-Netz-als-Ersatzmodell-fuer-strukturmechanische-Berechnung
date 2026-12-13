# Trainingsverfahren für das Multi-Fidelity-MLP am Sprungbalken

**Bei 384 Trainingsbalken erreichte BFGS über die drei Netzstarts den niedrigsten mittleren Fehler (0,324 %) und das niedrigste mittlere P95 (0,983 %).** Der Abstand zum zweitbesten Mittelwert beträgt 0,011 Prozentpunkte. Für diese Modellkonfiguration würde ich BFGS beibehalten. Die Ergebnisse gelten für die gewählten Einstellungen und dieselben 96 Prüfbalken wie in der [ursprünglichen Lernkurve](../stepped_beam_learningcurve/README.md).

![Je drei Netzstarts und ihr Mittelwert für MAPE und P95](vergleich.png)

## Genauigkeit und Trainingsaufwand

| Verfahren | MAPE | P95 | Größter Fehler | Alle sechs innerhalb 1 %, Ø von 96 | Median der Trainingszeiten |
|---|---:|---:|---:|---:|---:|
| BFGS | 0,324 % | 0,983 % | 4,048 % | 77,3 | 0,34 s |
| LM mit bayesscher Regularisierung | 0,335 % | 1,043 % | 4,171 % | 74,7 | 2,81 s |
| Levenberg–Marquardt (LM) | 0,336 % | 1,059 % | 4,267 % | 72,7 | 9,67 s |
| Adam | 0,341 % | 1,041 % | 4,101 % | 74,0 | 1,04 s |

Jeder Lauf enthält 96 × 6 absolute relative Frequenzfehler in Prozent gegenüber der 3D-FEM. MAPE ist der arithmetische Mittelwert, P95 der 548. kleinste der 576 Werte. Beide Kennzahlen und die Anzahl der Balken mit sechs Fehlern von jeweils höchstens 1 % wurden anschließend über die drei Starts gemittelt. Das Maximum umfasst alle Starts. Die Bewertung folgt den sechs Frequenzrängen ohne nachträgliche Sortierung. Ein Abgleich der 3D-Eigenformen fand nicht statt.

## Einfluss des Netzstarts

| Verfahren | MAPE Start 42 | MAPE Start 43 | MAPE Start 44 | Spannweite in Prozentpunkten |
|---|---:|---:|---:|---:|
| BFGS | 0,3205 % | 0,3237 % | 0,3281 % | 0,0076 |
| LM mit bayesscher Regularisierung | 0,3191 % | 0,3396 % | 0,3456 % | 0,0264 |
| LM | 0,3077 % | 0,3434 % | 0,3584 % | 0,0507 |
| Adam | 0,3444 % | 0,3457 % | 0,3339 % | 0,0118 |

LM erreichte mit Start 42 die niedrigste MAPE eines einzelnen Laufs. Im selben Lauf lag P95 bei 1,106 %. Mit Start 44 hatte LM die höchste MAPE des Vergleichs. Der Vergleich umfasst alle drei Starts ohne Auswahl anhand des Tests. Auf Ebene der einzelnen Prüfbalken unterbot LM bei 46 von 96 Balken die mittlere Abweichung von BFGS, die bayessche Variante bei 43 und Adam bei 40. Pro Balken gingen dafür die sechs Ränge und drei Starts gleich gewichtet ein.

## Versuchsplan

- **Daten** aus den [20 vorhandenen Referenzblöcken](../stepped_beam_learningcurve/references/). Balken 1–384 dienen dem Training, 385–480 dem Test. Die Berechnung der 1D-Frequenzen erfolgt aus den Geometrie- und Materialparametern. Es gab keine neue 3D-FEM-Rechnung.
- **Netz** mit fünf Eingaben (b/L, h₁/L, h₂/h₁, Sprungposition α, Querkontraktionszahl ν), einer Schicht mit zwölf tanh-Neuronen, sechs linearen Ausgaben und 150 Parametern inklusive Bias. Ziel je Rang ist log(f₃ᴰ/f₁ᴰ). Die Vorhersage in Hz ergibt sich aus der 1D-Frequenz mal der Exponentialfunktion der vorhergesagten Korrektur.
- **Gleiche Ausgangslage** durch dieselben Startgewichte und Biaswerte je Seed. Ein- und Ausgaben werden ausschließlich mit Mittelwert und Standardabweichung des Trainingssatzes standardisiert. Alle Verfahren nutzen jeweils den gesamten Trainingssatz. Die Testdaten gehen weder in die Optimierung noch in die Abbruchregeln ein.
- **Feste Einstellungen** ohne zusätzliche Hyperparametersuche. Bei BFGS, Adam und LM ist die Zielfunktion ½ · (Summe der quadrierten standardisierten Fehler / 384 + 0,001 · Summe der quadrierten Gewichte und Biaswerte). Die bayessche Variante passt die Gewichtung selbst an. Dieser Vergleich umfasst daher sowohl die Optimierung als auch die Regularisierung.

| Verfahren | Einstellung und beobachtetes Ende |
|---|---|
| BFGS | MATLAB `fminunc` mit analytischem Gradienten, Optimalitätstoleranz 10⁻⁵. Alle drei Läufe endeten mit Status 1 nach 343–438 Iterationen. |
| Adam | 2.500 vollständige Schritte mit Cosinusverlauf der Lernrate von 0,01 auf 0,0001, β₁ = 0,9, β₂ = 0,999, ε = 10⁻⁸. Die L2-Strafe ist Teil des Gradienten. Alle Starts durchliefen den festgelegten Plan. |
| LM | MATLAB [lsqnonlin](https://www.mathworks.com/help/optim/ug/lsqnonlin.html) mit analytischer Jacobi-Matrix und zusätzlichen Residuen für die L2-Strafe. Alle drei Läufe endeten mit Status 3 nach 149–268 Iterationen. |
| LM mit bayesscher Regularisierung | MATLAB [trainbr](https://www.mathworks.com/help/deeplearning/ref/trainbr.html) mit deaktivierter interner Vorverarbeitung und allen 384 Fällen im Training. In allen drei Läufen erreichte die Dämpfung μ ihre Obergrenze, nach 259, 243 und 1.643 Epochen. Die zurückgegebenen Netze wurden vollständig ausgewertet. Das Erreichen der Dämpfungsgrenze belegt keine Konvergenz zu einem Optimum. |

Pro Verfahren waren maximal 2.500 Iterationen oder Epochen vorgesehen. Ein Schritt hat je nach Verfahren einen anderen Rechenaufwand. Zeiten wurden mit MATLAB R2025b Update 1 bei einem MATLAB-Rechenthread gemessen. Je Verfahren gingen zwei Aufwärmschritte mit Start 41 voraus. Die Reihenfolge wurde zwischen den Starts rotiert. Gemessen wurde der Trainingsaufruf inklusive verfahrensspezifischer Einrichtung, ohne Datenladen, 1D-Rechnung, gemeinsame Skalierung und Test. Die drei Messungen pro Verfahren hängen von der jeweiligen Implementierung und aktuellen Systemlast ab. Beispielsweise schwankte die Trainingszeit der bayesschen Variante zwischen 2,57 und 20,50 Sekunden.

**Aussagegrenze.** Die Netzstarts variieren nur die Initialisierung. Der Testdatensatz war aus der Vorstudie bekannt. Es gibt keine unabhängige Bestätigung des kleinen Abstandes zwischen den Mittelwerten. Ob andere Lernraten, Trainingsmengen oder eine separate Validierung die Reihenfolge ändern, bleibt offen.

## Prüfung und Reproduktion

Der MATLAB-Lauf prüfte die gemeinsame Zielfunktion von LM und BFGS, die Ableitungen und die Vorwärtsrechnung des Netzes vor und nach dem Training mit bayesscher Regularisierung. Die 1.728 BFGS-Vorhersagen wichen von den gespeicherten Werten um höchstens 5,1 · 10⁻¹² Hz ab. Ein separater Abgleich der exportierten 6.912 Einzelwerte mit den bisherigen Referenzfrequenzen bestätigte die Kennzahlen aller zwölf Läufe.

Zum Wiederholen im Ordner `Code v2` in MATLAB den [Studienaufruf](../../studies/stepped_beam_optimizers/runStepOptimizers.m) ausführen. Er ersetzt die Tabellen und Modelle in diesem Ergebnisordner. Die ursprüngliche Lernkurve bleibt erhalten.

```matlab
run("studies/stepped_beam_optimizers/runStepOptimizers.m")
```

Die [Grafik](../../studies/stepped_beam_optimizers/plot_optimizers.py) lässt sich anschließend mit Python und Matplotlib über `python studies/stepped_beam_optimizers/plot_optimizers.py` aus den Einzelkennzahlen erstellen.

[Zusammenfassung](summary.csv) · [Einzelläufe](by_run.csv) · [Vorhersagen](predictions.csv) · [Gewichte und Standardisierung](models.mat)
