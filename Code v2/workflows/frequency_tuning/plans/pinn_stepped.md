# Parametrisches PINN für den Sprungbalken

**Forschungsfrage.** Kann das Netz die ersten sechs Eigenwerte eines gestuften Kragbalkens genauer vorhersagen, wenn Breite, Tiefe, Optimierer und Gewicht der physikalischen Nebenbedingungen zusammenpassen? Der Vergleich mit dem jeweiligen Kontrollnetz zeigt separat, welchen Beitrag die Physik leistet.

## Ausgangspunkt und Hypothesen

Im [Vorversuch vom 17.12.](../../../experiments/frequency_neural_v1/EINORDNUNG.md) betrug der mittlere relative Eigenwertfehler mit Physikterm 0,4629 % und ohne ihn 0,4712 %. Das gepaarte 95-%-Intervall der Differenz schloss null ein. Bei gleichzeitiger Vergrößerung aller Längen um 10 % und des E-Moduls um 21 % sank die Abweichung von der physikalisch geforderten Frequenzgleichheit dagegen von 0,06531 % auf 0,00145 %. Im [längeren Lauf](../../../experiments/frequency_neural_v1/long_budget.csv) fiel die Frequenz-MAPE des PINN bei 384 Trainingsbalken von 0,2314 % auf 0,2002 %. Das motiviert drei Hypothesen.

1. Das Höhenverhältnis h₂/h₁ und die Lage des Sprungs α beeinflussen die Frequenzkorrektur gemeinsam. Eine zweite tanh-Schicht oder mehr Neuronen könnten diese Abhängigkeit insbesondere bei starken Sprüngen und höheren Frequenzrängen besser erfassen.
2. Ein kleineres Physikgewicht β könnte bei begrenzter Trainingszeit mehr Anpassung an die 3D-Referenzen erlauben. Ein größeres β könnte den Skalierungsfehler weiter verringern. Die beiden Fehlerarten werden getrennt beurteilt.
3. Ein Einstieg mit Adam könnte bei tiefen Netzen die anschließende Optimierung mit L-BFGS erleichtern. Eine Verbesserung muss sich auf zurückgehaltenen Balken zeigen. Die Größen der Trainingsverluste sind bei verschiedenen β und Ridge-Gewichten direkt kaum vergleichbar.

## Die 24 Kandidaten

Die [Kandidatenliste](pinn_stepped.csv) fixiert die untersuchten Kombinationen. Die Kennungen beziehen sich auf die Spalte `id`.

| Kennungen | Vergleich und Zweck |
|---|---|
| 1–12 | Eine Schicht mit 24, 48 oder 96 Neuronen. Je Breite L-BFGS, Adam mit 0,01 bzw. 0,003 sowie Adam mit 0,01 und anschließend L-BFGS. Kandidat 1 entspricht der bisherigen Konfiguration für 384 Sprungbalken. |
| 13–15 und 5 | Gleiche Architektur und L-BFGS bei 48 Neuronen. β variiert über 0,1, 1, 10 und 100. |
| 16–17 und 5 | Ridge-Gewicht 0,0001, 0,001 oder 0,01 bei festem β = 10. |
| 18 und 1, 5, 9 | Weitere Verbreiterung auf 128 Neuronen unter L-BFGS. |
| 19–22 und 5, 8, 9, 12 | Zweite Schicht bei gleicher Breite und gleichem Optimierer. Je zwei Breiten und zwei Trainingsverfahren erlauben eine Prüfung, ob der Nutzen der Tiefe vom Optimierer abhängt. |
| 23–24 | Schwächere Physik- und Gewichtsstrafe bei einer bzw. zwei Schichten. Die Kombinationen 5, 14, 16 und 23 bilden bei einer Schicht ein vollständiges 2 × 2-Raster für β und Ridge. 23 gegen 24 isoliert die zusätzliche Schicht bei schwächeren Strafen. |

Beim Hybridverfahren läuft Adam im ersten Viertel des jeweiligen Budgets, danach L-BFGS. Die Rate 0 markiert in der CSV reines L-BFGS mit interner Schrittweitenwahl. `depth` zählt die tanh-Schichten gleicher Breite. `query=modes` kennzeichnet die 1D-Modeninformationen. `latent=0` kennzeichnet das Netz mit sechs direkten Korrekturausgängen.

## Physik und Grenzen

Wie im [Modell des Vorversuchs](../../frequency_neural/README.md) lernt das Netz pro Rang die standardisierte logarithmische Korrektur q = log(f₃ᴰ/f₁ᴰ). Bei festem dimensionslosem Profil, fester Querkontraktionszahl und unveränderten Modenkennungen skalieren beide Frequenzen mit √(E/ρ)/L. Der [Physikterm](../../frequency_neural/+freqnet/pinnLoss.m) bestraft daher mit β die quadrierten Ableitungen der standardisierten Ausgaben nach den standardisierten Größen log L, log E und log ρ an den Trainingspunkten. Die Skalierung aller Längen bewahrt b/L, h₁/L, h₂/h₁ und α. Veränderungen des Höhenverhältnisses oder der Sprungposition sind eigenständige Geometrieänderungen. Das Netz lernt deren Wirkung aus den FEM-Daten. Der Versuch prüft weder Verschiebungsfelder noch das räumliche Eigenformresiduum.

## Auswahl und Bewertung

Die Vorauswahl verwendet die [gespeicherten Trainingsfolds](../../../experiments/frequency_v1/folds.csv) der [Frequenzstudie](../../frequency/README.md). Alle sechs Ränge eines Balkens verbleiben im selben Fold. Standardisierungsparameter werden nur aus den jeweiligen Trainingszeilen berechnet. Die drei besten Kandidaten gehen anhand der mittleren Validierungs-MAPE der Frequenzen in die Intensivläufe. Bei Gleichstand folgen P95 und Kennung. Jeder Finalist erhält einen getrennten Kontrolllauf mit β = 0 und sonst identischen Einstellungen, Trainingsfällen und Starts.

Für den Vergleich zählen Frequenz-MAPE, P95 und der pro Vorhersage berechnete Eigenwertfehler 100 · |(f̂/f)² − 1| in Prozent. Ergänzend sind die vier Skalierungsproben des Vorversuchs, der sechste Rang, starke Sprünge, enge Frequenzabstände und Extrapolation aufschlussreich. Die Frequenzränge bleiben in der vorhergesagten Reihenfolge. Die [alten Testfälle](../../../experiments/frequency_v1/REPORT.md) dienen der Vergleichbarkeit und bleiben aus der Auswahl ausgeschlossen. Ein besseres Ergebnis auf diesen bekannten Fällen ist explorativ. Ein niedrigerer Skalierungsfehler allein belegt keinen Vorteil gegenüber dem dimensionslosen MLP oder GPR.
