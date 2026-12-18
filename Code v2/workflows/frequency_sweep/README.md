# Architekturstudie zu PINN und DeepONet

[Modellvergleich](../../experiments/frequency_sweep_v1/REPORT.md) · [Architekturen und Optimierer](../../experiments/frequency_sweep_v1/VERFAHREN.md) · [Unabhängige Bestätigung](../../experiments/frequency_sweep_v1/BESTAETIGUNG.md)

Welche drei der sieben Modellfamilien sollten wir für die Vorhersage der ersten sechs Eigenfrequenzen weiter untersuchen? Die Studie behandelt den gleichförmigen Kragbalken und den Sprungbalken gleichgewichtet. Sie knüpft an den [Vergleich der fünf Familien](../frequency/README.md) und den [neuronalen Vorversuch](../frequency_neural/README.md) an. Die Aufgabe bleibt die Korrektur des 1D-Balkenmodells auf die 3D-FEM mit quadratischen Hexaedern, konsistenter Masse und Netzteiler 3.

## Festgelegte Entscheidungsregel

Pro Balkentyp werden die sieben Familien bei 384 Trainingsfällen nach der mittleren absoluten relativen Abweichung der sechs Frequenzen geordnet. Kleinere Fehler erhalten bessere Ränge. Bei gleicher MAPE entscheidet das kleinere 95. Perzentil. Für die gemeinsame Rangliste zählt der Mittelwert der beiden Ränge. Bei Gleichstand gibt der schwierigere Sprungbalken den Ausschlag, zuerst über die MAPE und dann über das P95. Die Beta-null-Kontrolle und die reine 1D-Rechnung sind Diagnosen. Sie belegen keinen der sieben Plätze.

Die Ergebnisse auf den bekannten 384 Haupttestpaaren sind explorativ. Für eine davon getrennte Bestätigung werden alle sieben ausgewählten Modellfamilien auf 384 neuen Paaren geprüft. Die Auswahl wird nach dem Training eingefroren. Für die abschließende Empfehlung hat die neue Stichprobe Vorrang. Die Genauigkeit bezieht sich auf das gewählte FEM-Netz. Ein kleiner Fehler gegenüber diesem Netz ist kein Nachweis der Genauigkeit am realen Bauteil.

## Was wird trainiert?

Aus den 1D-Frequenzen und sechs nach Rang sortierten 3D-FEM-Frequenzen entsteht pro Rang die Zielgröße q = log(f₃ᴰ/f₁ᴰ). Die Rücktransformation lautet f̂ = f₁ᴰ exp(q̂). Der Prädiktor gibt die Ränge so zurück, wie sie das Netz liefert. Rangumkehrungen werden separat gezählt. Trainingsanteile bestimmen Mittelwerte und Standardabweichungen der kontinuierlichen Eingaben und Ziele sowie die Auswahl variabler Eingabespalten. Ein Balken mit seinen sechs Rängen bleibt immer in einem Fold.

- **DeepONet** lernt im Branch-Netz aus b/L, h₁/L, h₂/h₁, Sprungposition und Querkontraktionszahl einen Vektor mit p Koeffizienten. Das Trunk-Netz bildet diskrete Abfragen auf p tanh-Werte ab. Das Skalarprodukt plus gemeinsamer Bias liefert die standardisierte Korrektur. Die lokale Abfrage enthält Rang, 1D-Familie und Ordnung. `rank` nutzt nur den Rang, `family` nur Familie und Ordnung. Die Tiefe bezieht sich auf die versteckten Branch-Schichten. Diese diskrete Adaption ist auf sechs Rangfrequenzen beschränkt.
- **Parametrisches PINN** erhält zusätzlich zum dimensionslosen Profil die 1D-Modenkennungen aller Ränge sowie log L, log E und log ρ. Die exakte Ähnlichkeit f′ = √(a/d) f / c bei einer Skalierung aller Längen um c, des E-Moduls um a und der Dichte um d gilt auch für das 1D-Modell. Daher soll q bei festen dimensionslosen Eingaben unabhängig von diesen drei logarithmischen Koordinaten bleiben. Das PINN lernt mit Labels und einem analytisch berechneten Differentialterm im Parameterraum. Die räumliche Elastizitätsgleichung wird nur im 3D-Referenzmodell gelöst.
- **Kontrollnetz** erhält zu jedem gewählten PINN dieselben Daten, Startgewichte, Architektur und Optimierung mit β = 0. Es bekommt keine eigene Hyperparametersuche. Bei der Ähnlichkeitsprobe werden Längen × 1,10, E × 1,21, ρ × 1,21 und Längen/E gemeinsam geändert. Die 1D-Basis wird analytisch skaliert. Die resultierende Abweichung misst die Verletzung des Skalierungsgesetzes durch die gelernte Korrektur.

Für standardisierte Ziele T, Vorhersagen Y und N Balken verwenden beide Modelle die Zielfunktion

`J = ½ (‖Y−T‖²_F/N + ridge · ‖w‖² + β · Σⱼ ‖∂Y/∂zⱼ‖²_F/N)`.

Die Summe umfasst die drei standardisierten log-Skalen des PINN. Ridge schließt Biasparameter ein. Beim DeepONet entfällt der letzte Term. Die analytische Berechnung propagiert im PINN alle drei Tangenten durch jede Schicht und differenziert auch diese nach den Gewichten. Die drei glatten Aktivierungen tanh, SiLU und Softplus besitzen die dafür benötigten zweiten Ableitungen.

## Auswahl ausschließlich aus Trainingsdaten

Die [ursprünglichen Folds](../../experiments/frequency_v1/folds.csv) und alle 17 Trainingsauswahlen bleiben erhalten. Die beiden Geometrien und die beiden Netzfamilien werden getrennt optimiert. Kandidaten werden nach mittlerer Validierungs-MAPE in Hz, mittlerem P95 und schließlich ID sortiert. Die vier Folds sind gleich groß. Die Entscheidungsregel und die Startwerte gelten in allen vier Reihen.

| Stufe bei N = 384 | Inhalt | Budget je Fit |
| --- | --- | --- |
| Gezielte Vergleiche, IDs 1–24 | Die vorhandenen Pläne für [DeepONet am Sprungbalken](../frequency_tuning/plans/deeponet_stepped.csv), [DeepONet am gleichförmigen Balken](../frequency_tuning/plans/deeponet_uniform.csv) und [PINN](../frequency_tuning/plans/pinn_stepped.csv). Der PINN-Plan gilt für beide Geometrien. | Start 42, vier Folds, 600 Schritte |
| Vollständiges Raster, IDs 25–114 | 1–5 versteckte Schichten × 32/64 Neuronen × tanh/SiLU/Softplus × L-BFGS/Adam/Hybrid. Ridge 0,001, beim PINN β = 10, beim DeepONet p = 8 und lokale Abfrage. | Start 42, vier Folds, 600 Schritte |
| Lokale Suche, IDs ab 115 | Vom besten Ein-Schicht-Netz und vom besten tieferen Netz aus Breite, Optimierer, Lernrate und Ridge variieren. Beim PINN zusätzlich β von 0,01 bis 100. Beim DeepONet zusätzlich Abfrage und Basisgröße bis 32. Bereits geprüfte Kombinationen entfallen. | Start 42, vier Folds, 600 Schritte |
| Finale | Die ersten fünf, zusätzlich ID 1 und der beste Vertreter jeder Aktivierung, jedes Optimierers und beider Tiefenklassen. Doppelte IDs werden nur einmal trainiert. | Starts 42, 43 und 44, vier Folds, 2.500 Schritte ab Initialisierung |
| Neutraining | Die beste Konfiguration des Finales mit allen 384 Trainingsfällen und dazu die PINN-Kontrolle. Alle drei Starts werden gespeichert. | 2.500 Schritte |

Bei N = 24, 48, 96 und 192 hat jede der vier Auswahlen ein eigenes, vorher festgelegtes Panel mit acht Kandidaten. Dazu zählen die flachen tanh-Netze mit 12 und 24 Neuronen, die drei Optimierer bei 1 × 32 tanh, die beiden weiteren Aktivierungen bei 1 × 32 und L-BFGS sowie 2 × 32 tanh mit L-BFGS. Vier Folds, drei Starts und 600 Schritte gelten je Kandidat. Die größere 384er-Suche entscheidet keine der kleineren Auswahlen. Kandidaten-IDs sind lokal innerhalb der jeweiligen Kombination aus Geometrie, Methode, N und Auswahl.

Alle Fits verwenden den vollen Trainingsanteil. Adam verwendet bias-korrigierte Momente mit 0,9 und 0,999, ε = 10⁻⁸ und konstanter Lernrate. Im Raster beträgt sie 0,01. Der Hybrid beginnt mit Adam für ein Viertel der Schritte und wechselt zu L-BFGS. L-BFGS nutzt MATLAB `fminunc`, eine Optimalitätstoleranz von 10⁻⁵ und bis zu drei Funktionsauswertungen je budgetierter Iteration. Die Optimierer haben bei gleicher Schrittzahl unterschiedliche Rechenkosten. Flag 0 umfasst einen regulär ausgeschöpften Etat, bei Adam die feste Schrittzahl. Negative Flags oder nichtendliche Werte stoppen den Lauf. In den Auswertungen bleiben endliche Fits am Iterationslimit enthalten.

## Test, Unsicherheit und Aufwand

Die fünf früheren Verfahren nutzen die eingefrorenen Modelle mit Modeninformation. Diese Eingabevariante hat für N = 384 je Verfahren und Geometrie die niedrigste archivierte CV-MAPE. Das frühere Training wird nicht wiederholt. Bei der Bestätigung lädt MATLAB die originalen Gewichte anhand der SHA-256-Prüfsummen. Der Vergleich bewertet die erreichten Modelle unter ihren jeweiligen Suchbudgets.

1. Der frühere Haupttest enthält 384 Paare. Hinzu kommen je 48 für enge 1D-Abstände und Extrapolation. Die beiden Zusatzgruppen bleiben eigenständig.
2. Für den neuen Test zieht der MATLAB-Zufallsstrom `mt19937ar` mit Start 2026121701 im ursprünglichen Parameterbereich 384 Paare mit je 128 pro Höhenverhältnis-Drittel. L, b und h₁ werden auf Überschneidungen mit der früheren Studie und dem Vorversuch geprüft. Alle Vorhersagen werden vor den 768 neuen 3D-Lösungen gespeichert und gehasht.
3. Pro Start und Auswahl werden die relativen Absolutfehler aller Balken und Ränge gemittelt. P95 ist die Beobachtung an Position ⌈0,95 n⌉. Für λ = (2πf)² gilt je Beobachtung 100 · |(f̂/f)² − 1|. Erst die Kennzahlen werden über Starts und Auswahlen gemittelt. Die gepaarten Bootstrap-Stichproben ziehen ganze Balkenpaare innerhalb der drei Schichten. Sie erfassen die Streuung der Testfälle bei festen Modellen. Die Intervalle sind punktweise.
4. Die Inferenzzeit misst den ersten Start nach Warmlauf einschließlich 1D-Rechnung. Je Modell werden 12 gleichmäßig verteilte neue Fälle je 30-mal seriell gerechnet. Berichtet wird der Median der zwölf Mediane. Zusätzlich werden drei komplette Stapel mit je 384 Balken gemessen. Summierte parallele Trainingszeiten sind keine Wandzeiten.
5. Als nachträgliche Diagnose wird der Sprungbalken mit dem größten Einzelfehler aller sieben Verfahren zusätzlich mit Netzteiler 4 gerechnet. Die Berechnung verwendet weiterhin die ursprüngliche Eingabe und belässt den Fall und seine Referenz mit Netzteiler 3 in der Wertung. Angaben zu den drei Stärkegruppen und den Extremfällen stehen im Bestätigungsbericht.

## Reproduktion aus Code v2

MATLAB R2025b mit Java, Optimization Toolbox und Statistics and Machine Learning Toolbox. Für mehrere Worker ist die Parallel Computing Toolbox erforderlich. Die Berichte benötigen Python 3 mit NumPy, pandas, SciPy und Matplotlib. Die Umgebungsvariable `FREQUENCY_PYTHON` kann auf den Interpreter zeigen.

```matlab
runFrequencySweep("status")
assertSuccess(runtests("tests/FrequencySweep"+["Deep","Design","Pinn","Scaling"]+"Test.m"))
runFrequencySweep("all",4,"frequency_sweep_repeat")
```

Nach dem Standardlauf prüft `assertSuccess(runtests("tests/FrequencySweepSavedTest.m"))` zusätzlich die Prüfsummen und die Übereinstimmung der Einzelvorhersagen mit der gespeicherten Testtabelle.

Zur Anwendung auf einen einzelnen Balken bietet `compareSweepSpectrum` die sieben Vorhersagen zusammen mit der 1D-Basis und der Kontrolle. Die beiden Tabellen haben sechs Zeilen für die Frequenzen in Hz bzw. die Eigenwerte in s⁻². Der dritte Parameter wählt einen der Starts 42, 43 oder 44. Für einen gleichförmigen Balken das Höhenverhältnis auf 1 setzen.

```matlab
x = [.90 .08 .10 .60 .40 140e9 .30 6000];  % L, b, h1, h2/h1, alpha, E, nu, rho
[fHz,lambda] = compareSweepSpectrum(x,true,42)  % zusätzlich mit 3D-FEM
```

Phasen sind `train`, `evaluate`, `confirm` und `report`. Mit 0 Workern ist der Lauf seriell. Die FEM nutzt maximal zwei Worker. Nur einen Lauf je Ausgabeordner starten. Ein erneuter Aufruf setzt an abgeschlossenen Validierungsblöcken, Modellbündeln und FEM-Blöcken an. Eine Änderung der Trainingsdaten, Pläne oder Fit-Funktionen erfordert einen neuen Namen. Die Prüfsummen gelten für die lokale Byte-Darstellung der Dateien.

Der Standardordner ist `experiments/frequency_sweep_v1`. Darin enthält `candidates.csv` alle lokalen Definitionen und `validation.csv` die einzelnen Folds. `choices.csv` verbindet Gewinner mit den Modellbündeln in `models`. Die PINN-Bündel enthalten zusätzlich die Kontrollnetze. `fit_status.csv` enthält Laufzeit, Optimiererstatus und Anzahl der Funktionsaufrufe der endgültigen Fits. `freeze.csv` sichert Modelle und Auswahl. `confirmation_design.csv`, `confirmation_predictions.csv` und `confirmation.csv` dokumentieren neue Eingaben, Prognosen und 3D-Referenzen.
