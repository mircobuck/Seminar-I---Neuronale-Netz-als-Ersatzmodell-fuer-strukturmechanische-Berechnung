# DeepONet am Sprungbalken

**Forschungsfrage.** Hilft eine größere gemeinsame Basis, die sechs Rangfrequenzen bei wechselnden Schwingungsfamilien genauer zu korrigieren? Die [24 Kandidaten](deeponet_stepped.csv) verbinden diese Frage mit einem Vergleich von Netzbreite, L-BFGS, Adam und dem Wechsel zwischen beiden Optimierern.

## Motivation aus den Trainingsdaten

Im [ersten DeepONet-Versuch](../../../experiments/frequency_neural_v1/validation.csv) sank die mittlere Frequenz-MAPE in der Kreuzvalidierung bei 384 Sprungbalken von 0,1883 % mit 12 auf 0,1526 % mit 24 Neuronen. Das Mittel umfasst je vier Folds und drei Starts. Die neue Suche prüft, ob der Vorteil bei breiteren Netzen anhält.

Die [384 Trainingsbalken](../../../experiments/frequency_v1/training.csv) zeigen besonders bei höheren Rängen einen Wechsel der 1D-Moden. Auf Rang sechs liegen 170-mal By3, 120-mal Bz3, 62-mal A1, 31-mal T1 und einmal T2. Ein Netz mit alleiniger Rangabfrage muss diese unterschiedlichen Fälle aus dem Balkenprofil unterscheiden. Die lokale Abfrage gibt dem Netz zusätzlich die Familie und Ordnung aus der 1D-Rechnung.

## Modell

Das Branch-Netz erhält Breite und Ausgangshöhe relativ zur Länge, das Höhenverhältnis, die relative Sprungposition und die Querkontraktionszahl. Aus diesen fünf Eingaben berechnet es einen gemeinsamen Koeffizientenvektor. Das Trunk-Netz liefert für jede der sechs Abfragen einen gleich langen Vektor. Das Skalarprodukt plus Bias sagt die pro Rang standardisierte Korrektur log(f₃ᴰ/f₁ᴰ) voraus. Die Rücktransformation liefert die Frequenz in Hz. Die Eigenwerte folgen mit λ = (2πf)².

Die Spalte `depth` zählt die tanh-Schichten im Branch-Netz, `latent` die Komponenten im Skalarprodukt. `ridge` gewichtet die quadratische Gewichtsstrafe. Für alle DeepONets gilt β = 0. Bei L-BFGS kennzeichnet `rate = 0` die interne Schrittweitensuche. Der Hybrid nutzt im ersten Viertel des Trainingsbudgets Adam und anschließend L-BFGS.

## Geplante Vergleiche

| Kandidaten | Geänderte Größe | Hypothese und Auswertung |
|---|---|---|
| 1–12 | Breiten 24, 48, 96 und vier Trainingsvarianten | Breitere Netze könnten Wechselwirkungen von Sprungposition und Höhenverhältnis erfassen. Je Breite L-BFGS, Adam mit 0,01 oder 0,003 und Hybrid mit 0,01 vergleichen. ID 1 bildet die Architektur des ersten Versuchs ab. |
| 5, 13, 15, 20 | Eine oder zwei Schichten, acht oder 16 Komponenten | Das 2 × 2-Design zeigt, ob die zweite Schicht stärker hilft, wenn die Basis größer wird. |
| 14, 5, 15 | Vier, acht oder 16 Komponenten | Eine kleine gemeinsame Basis könnte seltene Moden schlechter beschreiben. Bei wenigen Trainingsbalken könnte sie die Streuung begrenzen. |
| 16, 5, 17 | Rang, lokale Abfrage oder Familie und Ordnung | Erwartet wird ein Vorteil der lokalen Abfrage auf den Rängen fünf und sechs. Auch bei `family` bleiben die rangweise Standardisierung und die 1D-Frequenzen erhalten. |
| 18, 5, 19 | Gewichtsstrafe 0,0001, 0,001 oder 0,01 | Eine schwächere Strafe könnte den mittleren Fehler senken. Ein ansteigendes P95 würde auf schlechtere Ergebnisse im oberen Fehlerbereich hinweisen. |
| 20–21 und 23–24 | Hybrid gegenüber L-BFGS für zwei größere Architekturen | Die Wirkung des Adam-Starts kann sich mit der Tiefe und der Breite ändern. ID 22 verbindet die Vergleiche 15 → 22 für die Strafe und 22 → 23 für die Breite. |

## Auswahl und Grenzen

Die Auswahl verwendet die [bestehenden Trainingsfolds](../../../experiments/frequency_v1/folds.csv). Alle sechs Ränge eines Balkens bleiben zusammen. Standardisierung und Modellfit erfolgen im jeweiligen Trainingsanteil. Innerhalb derselben Vergleichsstufe zählen mittlere Frequenz-MAPE, dann mittleres P95 und schließlich die Kandidaten-ID. Die drei bestplatzierten Varianten gehen in die Intensivläufe. Alle Vergleiche benennen Trainingsgröße und Budget, da sich die Rangfolge mit beiden ändern kann. Optimiererschritte können unterschiedlich viel Rechenzeit erfordern.

Für den Abgleich mit der [Hauptstudie](../../../experiments/frequency_v1/REPORT.md) und dem [ersten DeepONet-Lauf](../../../experiments/frequency_neural_v1/REPORT.md) die Frequenzen ohne Umsortierung auswerten. Den relativen Eigenwertfehler je Rang als 100 · |(f̂/f)² − 1| bilden und erst anschließend mitteln. Enge Abstände und Extrapolation getrennt vom Haupttest betrachten. Die historischen Testfälle wurden bereits ausgewertet. Wiederholte Vergleiche auf ihnen bleiben explorativ.

Das Trunk-Netz verarbeitet diskrete Modenabfragen. Die 1D-Kennung kann an einer Kreuzung von der tatsächlichen 3D-Schwingungsfamilie abweichen. Ein einzelner T2-Fall erlaubt keine belastbare Aussage über diese Untergruppe. Änderungen an den Abfragen verändern auch die Parameterzahl des Trunk-Netzes. Die Studie untersucht die Vorhersage von sechs Rangfrequenzen und ihren Eigenwerten. Räumliche Eigenformen und weitere Ränge sind eigene Aufgaben.

[Grundmodell und Gleichungen](../../frequency_neural/README.md) · [Geometriemerkmale](../../frequency/+freqstudy/features.m) · [Bisherige Abfragen](../../frequency_neural/+freqnet/inputs.m)
