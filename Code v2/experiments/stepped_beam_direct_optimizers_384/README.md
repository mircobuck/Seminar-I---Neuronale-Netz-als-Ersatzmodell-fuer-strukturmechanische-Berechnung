# Klassisches MLP am Sprungbalken

**Levenberg–Marquardt mit bayesscher Regularisierung (BR) lieferte bei allen drei Netzstarts den niedrigsten mittleren relativen Absolutfehler.** Gegenüber BFGS fiel die MAPE von 4,644 % auf 4,398 %. Das entspricht 0,246 Prozentpunkten oder 5,3 % relativ. BR erreichte auch das niedrigste P95, hatte aber gleichzeitig den größten Einzelfehler.

![Vergleich der zwölf Trainingsläufe](vergleich.png)

## Was unterscheidet die Verfahren?

| Verfahren | MAPE | P95 | Größter Fehler | Alle sechs innerhalb 5 %, Ø von 96 | Trainingszeit, Median |
|---|---:|---:|---:|---:|---:|
| LM mit bayesscher Regularisierung | 4,398 % | 12,135 % | 55,523 % | 19,0 | 3,05 s |
| BFGS | 4,644 % | 13,755 % | 45,169 % | 16,7 | 0,30 s |
| Levenberg–Marquardt (LM) | 4,789 % | 13,808 % | 41,206 % | 14,3 | 16,55 s |
| Adam | 5,210 % | 14,020 % | 50,898 % | 11,0 | 0,52 s |

Auf keinem Testbalken erreichten alle sechs Frequenzen in einem Lauf gleichzeitig einen Fehler von höchstens 1 %. Die 5-%-Spalte ist eine ergänzende Auswertung. Bei BR lagen 17, 18 und 22 der 96 Balken je Start innerhalb dieser Grenze. Die MAPE je Balken über sechs Ränge und drei Starts war bei BR in 54 von 96 Fällen niedriger als bei BFGS.

Der größte Einzelwert von BR trat beim Testbalken 405 mit Start 44 auf. Für die zweite Eigenfrequenz ergaben sich 56,19 Hz gegenüber 36,13 Hz aus der 3D-FEM. Alle Vorhersagen waren positiv. Je nach Lauf gab es bei 9 bis 13 der 96 Balken mindestens eine Vertauschung der Frequenzränge. Die Auswertung übernimmt alle Vorhersagen unverändert.

## Vergleich der Startgewichte und Modellansätze

| Verfahren | Direkt, Start 42 | Direkt, Start 43 | Direkt, Start 44 | Direkt, Mittel | Multi-Fidelity, Mittel |
|---|---:|---:|---:|---:|---:|
| LM mit bayesscher Regularisierung | 4,327 % | 4,414 % | 4,451 % | 4,398 % | 0,335 % |
| BFGS | 4,678 % | 4,759 % | 4,495 % | 4,644 % | 0,324 % |
| LM | 4,583 % | 5,105 % | 4,679 % | 4,789 % | 0,336 % |
| Adam | 5,149 % | 5,271 % | 5,209 % | 5,210 % | 0,341 % |

Die letzte Spalte stammt aus der [Multi-Fidelity-Studie](../stepped_beam_optimizers_384/README.md) mit denselben Geometrien und Referenzfrequenzen. Die direkte Variante lernt Frequenzen aus acht Eingaben. Die Multi-Fidelity-Variante nutzt fünf dimensionslose Eingaben und korrigiert die 1D-Frequenzen über ein logarithmisches Verhältnis. Diese Unterschiede wirken gemeinsam. Auch das reine 1D-Modell erreichte in der [Lernkurve](../stepped_beam_learningcurve/README.md) mit 0,717 % eine niedrigere MAPE als alle vier direkten Netze.

## Versuchsplan und Grenzen

- **Daten und Netz.** 384 Trainingsbalken (1–384) und 96 getrennte Testbalken (385–480) aus den [vorhandenen Referenzblöcken](../stepped_beam_learningcurve/references/). Eingaben sind Länge, Breite, Anfangshöhe, Höhenverhältnis, relative Sprungposition, E-Modul, Querkontraktionszahl und Dichte. Auf zwölf tanh-Neuronen folgen sechs lineare Ausgaben für die Eigenfrequenzen in Hz. Das Netz hat 186 Parameter einschließlich Bias. Es benötigt keine 1D-Lösung. Die Standardisierung von Eingaben und Zielen nutzt nur die 384 Trainingsfälle.
- **Vergleich.** Je Start identische Gewichte und Biaswerte für alle vier Verfahren. Bei BFGS, Adam und LM ist die Zielfunktion ½ · (Summe der quadrierten standardisierten Fehler / 384 + 0,001 · Summe der quadrierten Gewichte und Biaswerte). BR passt die Gewichtung während des Trainings an. Damit werden auch unterschiedliche Regularisierungen verglichen.
- **Abbruch.** Maximal 2.500 Iterationen oder Epochen. BFGS mit analytischem Gradienten endete jeweils mit Status 1 nach 367–755 Schritten, LM mit analytischer Jacobi-Matrix jeweils mit Status 3 nach 133–536 Schritten. Adam durchlief 2.500 Schritte mit vollständigem Trainingssatz und kosinusförmig fallender Lernrate von 0,01 auf 0,0001. BR erreichte nach 344, 196 und 120 Epochen die Dämpfungsobergrenze von `trainbr`. Die zurückgegebenen Netze wurden ausgewertet. Das Erreichen der Grenze belegt keine Konvergenz zu einem Optimum.
- **Kennzahlen.** Für jede Vorhersage gilt Fehler in Prozent = 100 · |Vorhersage / 3D-FEM − 1|. MAPE und P95 werden zunächst über 576 Frequenzen je Lauf berechnet und danach über die drei Starts gemittelt. P95 ist der 548. kleinste Wert je Lauf. Das Maximum umfasst alle Starts. Verglichen werden Frequenzränge.
- **Aufwand.** MATLAB R2025b Update 1, ein MATLAB-Rechenthread. Je Verfahren zwei Aufwärmschritte mit Start 41, dann rotierende Reihenfolge. Die Zeit umfasst den jeweiligen Trainingsaufruf einschließlich verfahrensspezifischer Einrichtung. Datenladen, gemeinsame Skalierung und Test sind ausgeklammert. Drei Zeitmessungen sind abhängig von Implementierung und Systemlast.
- **Aussagekraft.** Die Einstellungen standen vor der Auswertung fest. Es gab keine zusätzliche Hyperparametersuche. Die drei Starts messen die Streuung durch die Initialisierung auf einem bereits aus der Vorstudie bekannten Testdatensatz. Ein unabhängiger Abschlusstest auf weiteren Geometrien steht aus.

## Reproduktion und Kontrollen

Aus `Code v2` in MATLAB ausführen. Der [Aufruf](../../studies/stepped_beam_optimizers/runDirectOptimizers.m) ersetzt die Tabellen und Modelle dieses Verzeichnisses. Die [gemeinsame Trainingsfunktion](../../studies/stepped_beam_optimizers/compareStepOptimizers.m) liest die vorhandenen FEM-Referenzen schreibgeschützt.

```matlab
run("studies/stepped_beam_optimizers/runDirectOptimizers.m")
```

Der [Plot](../../studies/stepped_beam_optimizers/plot_optimizers.py) entsteht mit `python studies/stepped_beam_optimizers/plot_optimizers.py --direct`. MATLAB prüfte die Ableitungen und die Initialisierung von BR. Die 1.728 BFGS-Vorhersagen wichen von der bisherigen Lernkurve um maximal 5,1 · 10⁻¹² Hz ab. Eine separate Rekonstruktion aus den Gewichten mit NumPy bestätigte alle 6.912 Vorhersagen bis auf maximal 5,5 · 10⁻¹² Hz. Die Kennzahlen und die Skalierung anhand der Trainingsdaten wurden unabhängig nachgerechnet.

[Zusammenfassung](summary.csv) · [Einzelläufe](by_run.csv) · [Vorhersagen](predictions.csv) · [Gewichte und Standardisierung](models.mat)
