# DeepONet für den gleichförmigen Kragbalken

**Leitfrage.** Ist die Abfrage der 1D-Schwingungsfamilie für die sechs Eigenwerte wichtiger als zusätzliche Neuronen? Die [24 Kandidaten](deeponet_uniform.csv) prüfen das im Vergleich mit dem bisherigen DeepONet. GPR und MLP mit Moden bleiben externe Referenzen auf denselben Balken.

## Ausgangslage

Beim Normalbalken sind das Höhenverhältnis 1 und die virtuelle Trennstelle 0,5 konstant. Nach Wegfall dieser Spalten beschreiben b/L, h/L und ν den Balken im Branch-Netz. Das Trunk-Netz liefert pro Abfrage einen Vektor. Sein Skalarprodukt mit den Koeffizienten des Branch-Netzes plus Bias ergibt die standardisierte Korrektur. Nach Rücktransformation gilt f̂ = f₁ᴰ · exp(q̂) mit q = log(f₃ᴰ / f₁ᴰ). Daraus folgt λ̂ = (2πf̂)².

Zwei Beobachtungen motivieren die Auswahl.

- In der [früheren Validierung](../../../experiments/frequency_neural_v1/validation.csv) mit 384 Trainingsbalken ergaben 12 Neuronen 0,00980 % mittleren Frequenzfehler, 24 Neuronen 0,01085 %. Beide Mittel umfassen vier Folds und drei Starts. ID 13 bewahrt die Architektur des damaligen Siegers als Vergleich.
- In den [384 Trainingsfällen](../../../experiments/frequency_v1/training.csv) trägt Rang 4 die 1D-Kennungen Bz2 bei 252, T1 bei 104 und By2 bei 28 Balken. Rang 5 trägt T1 bei 277 und Bz2 bei 107 Balken. Der [frühere Haupttest](../../../experiments/frequency_neural_v1/by_rank.csv) zeigte für diese beiden Ränge mit 0,01663 % und 0,01459 % die höchsten mittleren Frequenzfehler. Ein Zusammenhang mit wechselnden Familien ist plausibel, aber damit noch nicht nachgewiesen.

## Vergleiche und Hypothesen

| Kandidaten | Geänderte Größe | Zu prüfende Erwartung |
|---|---|---|
| 1–12 | Breite 24, 48, 96 kombiniert mit L-BFGS, Adam mit 0,01 oder 0,003 und Adam gefolgt von L-BFGS | Ein breiteres Netz könnte bei gleichem Optimierer helfen. Der Vergleich innerhalb einer Breite zeigt, wie stark die Optimierung das Ergebnis beeinflusst. |
| 13 gegen 1, 14 gegen 4 | Breite 12 statt 24 | Bei nur drei variablen Branch-Eingaben könnte die kleinere Architektur unter beiden Optimierungsverfahren ausreichen. |
| 15 gegen 1, 16 gegen 4 | Zwei tanh-Schichten im Branch-Netz statt einer | Eine weitere Schicht kann den gemeinsamen Verlauf der Korrekturen besser abbilden. Die Zahl der Parameter steigt dabei ebenfalls. |
| 17, 1, 18 | Vier, acht oder sechzehn gemeinsame Basiskomponenten | Vier Komponenten könnten unnötige Freiheitsgrade begrenzen. Sechzehn könnten bei wechselnden Familien helfen. |
| 19, 1, 20 | Nur Rang, alle drei Kennungen oder nur Familie und Ordnung im Trunk-Netz | Wenn die Familie entscheidend ist, sollte ID 19 besonders auf Rang 4 und 5 mehr Fehler zeigen. ID 20 prüft den Zusatznutzen des Rangs im Trunk-Netz. |
| 21, 1, 22 | L2-Gewicht 0,0001, 0,001 oder 0,01 | Stärkere Regularisierung könnte bei wenigen Fällen das 95. Perzentil senken, bei vielen Fällen aber den mittleren Fehler erhöhen. |
| 23 gegen 13, 24 gegen 4 | Familie und Ordnung ohne explizite Rangkennung bei kleinerer Breite bzw. hybrider Optimierung | Prüfen, ob sich der Effekt aus dem Vergleich 20 gegen 1 wiederholt. |

Beim hybriden Verfahren verwendet Adam das erste Viertel des jeweiligen Budgets, danach übernimmt L-BFGS. Die Spalte `rate` beschreibt nur Adam. Der Wert 0 markiert reines L-BFGS. Die Breite bezeichnet die Neuronen je versteckter Branch-Schicht, `latent` die Länge der beiden Vektoren im Skalarprodukt. Alle 24 Varianten nutzen β = 0.

## Auswahl und Grenzen

Die Auswahl nutzt die [vorhandenen Trainingsfolds](../../../experiments/frequency_v1/folds.csv) und deren vollständige Balken. Zuerst zählt die mittlere Frequenz-MAPE, danach das mittlere P95 und bei Gleichstand die kleinere ID. Die drei bestplatzierten Varianten gehen in die Intensivläufe. Bei der Auswertung werden zusätzlich der relative Eigenwertfehler, die sechs Einzelränge, enge Frequenzabstände und Extrapolation getrennt betrachtet. Die bekannten Testfälle dienen der Einordnung. Sie werden bei der Kandidatenauswahl nicht erneut bewertet.

Die Ausgabeskalierung bleibt rangweise. Auch `family` enthält damit außerhalb des Trunk-Netzes noch Ranginformation. `rank` benötigt weiterhin die 1D-Frequenzen für die Korrektur. Keine Variante identifiziert 3D-Eigenformen oder prognostiziert einen siebten Rang. Unterschiede bei gleicher Schrittzahl können mit unterschiedlichem Rechenaufwand verbunden sein. Die gezielten Vergleiche erlauben keine Aussage über alle möglichen Kombinationen.

Grundlage sind die bisherigen [Geometriemerkmale](../../frequency/+freqstudy/features.m), [Trunk-Eingaben](../../frequency_neural/+freqnet/inputs.m), [Operatorberechnung](../../frequency_neural/+freqnet/operator.m) und [Trainingsvorschrift](../../frequency_neural/+freqnet/fit.m).
