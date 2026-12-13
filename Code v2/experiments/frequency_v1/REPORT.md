# Eigenfrequenzen gleichförmiger Balken und Sprungbalken

Welche Kombination aus Regressor, physikalischer Skalierung und Modeninformation sagt die ersten sechs Eigenfrequenzen mit möglichst wenigen 3D-FEM-Trainingsfällen voraus?

## Fazit für 384 Trainingsbalken je Geometrie

**Gleichförmiger Balken** · Das vor dem Haupttest ausgewählte Modell **GPR · Mit Moden** erreichte 0,0052 % mittleren absoluten relativen Fehler gegenüber 0,6031 % für das reine 1D-Modell. Bei 384 von 384 Balken lagen alle sechs Frequenzen innerhalb von 1 % der 3D-Referenz.

**Sprungbalken** · Das vor dem Haupttest ausgewählte Modell **GPR · Mit Moden** erreichte 0,0747 % mittleren absoluten relativen Fehler gegenüber 0,7387 % für das reine 1D-Modell. Bei 370 von 384 Balken lagen alle sechs Frequenzen innerhalb von 1 % der 3D-Referenz.

**Modeninformation half bei allen fünf Regressionsverfahren und beiden Geometrien.** Gegenüber der 1D-Korrektur allein sank die MAPE in allen zehn Vergleichen. Jeder dieser Unterschiede blieb nach Holm-Korrektur über die 30 Hauptvergleiche statistisch signifikant (p < 0,05).

Bei den Modellen mit Modeninformation senkte POD die MAPE in keinem der vier Vergleiche mit dem jeweiligen MLP oder GPR ohne POD. Dieser Vergleich ist deskriptiv. Bei Rang sechs bleibt die Zahl der Zielgrößen unverändert.

Die Fehler beziehen sich auf das verwendete 3D-Basisnetz. Bei den 24 Balken der Netzprüfung änderte sich eine Frequenz am selben Rang durch Verfeinerung um bis zu 0,4977 %. Die Übereinstimmung mit dem Basisnetz allein erlaubt daher keine gleich genaue Aussage über reale Balken.

## Auswahl allein über die Kreuzvalidierung

Vor dem Haupttest entscheidet für jede Geometrie, Trainingsgröße und Auswahl das kleinste mittlere Validierungs-MAPE unter den 20 abgestimmten Verfahren. Bei Gleichstand folgen P95 und Kandidatennummer. Die fünf festen Kontrollen stehen außerhalb dieser Auswahl. Alle folgenden Siegerangaben beziehen sich auf dieses Kriterium.

**Gleichförmiger Balken · GPR · Mit Moden.** Bei 384 Trainingsbalken fiel die Wahl auf Kandidat 2 (ARD-Matérn 5/2, σ = 0,0010). Der mittlere Fehler betrug in der Validierung 0,008 % und im Haupttest **0,005 %**. Das mittlere P95 im Haupttest lag bei 0,018 %, der größte Einzelfehler bei 0,532 %.

**Sprungbalken · GPR · Mit Moden.** Bei 384 Trainingsbalken fiel die Wahl auf Kandidat 1 (ARD-Matérn 5/2, σ = 0,0001). Der mittlere Fehler betrug in der Validierung 0,100 % und im Haupttest **0,075 %**. Das mittlere P95 im Haupttest lag bei 0,313 %, der größte Einzelfehler bei 3,446 %.

Beim Vergleich der Auswahlregel über die Trainingsgrößen zählt jede Teilmenge gleich, auch wenn sie unterschiedlich viele Netzstarts hat. Die eingesetzten Verfahren dürfen hier zwischen Teilmengen wechseln. Alle Werte sind MAPE in Prozent.

| Geometrie | N | Validierung | Haupttest | Enge Abstände | Extrapolation |
|---|---:|---:|---:|---:|---:|
| Gleichförmiger Balken | 24 | 0,042 | 0,021 | 0,037 | 0,035 |
| Gleichförmiger Balken | 48 | 0,014 | 0,011 | 0,028 | 0,018 |
| Gleichförmiger Balken | 96 | 0,011 | 0,009 | 0,024 | 0,014 |
| Gleichförmiger Balken | 192 | 0,010 | 0,008 | 0,023 | 0,013 |
| Gleichförmiger Balken | 384 | 0,008 | 0,005 | 0,022 | 0,007 |
| Sprungbalken | 24 | 0,573 | 0,496 | 0,522 | 0,588 |
| Sprungbalken | 48 | 0,382 | 0,319 | 0,393 | 0,421 |
| Sprungbalken | 96 | 0,223 | 0,188 | 0,267 | 0,249 |
| Sprungbalken | 192 | 0,149 | 0,112 | 0,185 | 0,187 |
| Sprungbalken | 384 | 0,100 | 0,075 | 0,143 | 0,121 |

## Lernkurven und vollständiger Modellvergleich

Die Lernkurven verwenden den Haupttest. Jeder Punkt mittelt die Fehler der Einzelmodelle über Auswahlen und Starts. Gestrichelte Linien markieren feste Kontrollen. Die Tabellen zeigen für 384 Trainingsbalken MAPE, P95 und den größten Einzelfehler in Prozent sowie den mittleren absoluten Fehler in Hz. Die letzten zwei Spalten geben die MAPE der Zusatztests in Prozent an.

„Alle sechs“ zählt Balken mit höchstens 1 % Abweichung auf jedem Rang. „Invers“ zählt Balken mit mindestens einem absteigenden Frequenzpaar, „≤ 0“ einzelne nichtpositive Frequenzwerte. Die Anzahlen sind Mittelwerte je Lauf des Haupttests mit 384 Balken und 2.304 Frequenzwerten. Kein Ergebnis wurde sortiert oder abgeschnitten. Sternchen kennzeichnen feste Kontrollen.

### Gleichförmiger Balken

![Vier Lernkurvenfelder für Gleichförmiger Balken](figures/learning_uniform.png)

| Modell | MAPE | P95 | Max. | MAE (Hz) | Alle sechs | Invers | ≤ 0 | Eng | Extra |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| MLP · Direkt | 1,237 | 3,445 | 21,600 | 7,81 | 38,3 | 5,3 | 0,0 | 1,405 | 2,463 |
| MLP · Skaliert | 0,496 | 1,848 | 6,262 | 2,92 | 269,3 | 3,0 | 0,0 | 0,897 | 1,007 |
| MLP · 1D-Korrektur | 0,016 | 0,057 | 0,627 | 0,14 | 384,0 | 1,0 | 0,0 | 0,028 | 0,026 |
| MLP · Mit Moden | 0,009 | 0,031 | 0,391 | 0,07 | 384,0 | 1,0 | 0,0 | 0,025 | 0,015 |
| RBF mit Ridge · Direkt | 2,918 | 9,069 | 29,300 | 15,53 | 4,0 | 1,0 | 0,0 | 2,870 | 5,828 |
| RBF mit Ridge · Skaliert | 0,690 | 2,231 | 15,346 | 4,14 | 221,0 | 0,0 | 0,0 | 1,001 | 1,773 |
| RBF mit Ridge · 1D-Korrektur | 0,030 | 0,139 | 0,606 | 0,28 | 384,0 | 1,0 | 0,0 | 0,044 | 0,052 |
| RBF mit Ridge · Mit Moden | 0,009 | 0,035 | 0,383 | 0,07 | 384,0 | 2,0 | 0,0 | 0,026 | 0,016 |
| POD + MLP · Direkt | 2,272 | 6,889 | 38,229 | 11,88 | 24,7 | 3,3 | 0,0 | 2,324 | 4,383 |
| POD + MLP · Skaliert | 0,516 | 1,690 | 6,092 | 3,03 | 271,7 | 0,0 | 0,0 | 0,902 | 1,033 |
| POD + MLP · 1D-Korrektur | 0,020 | 0,080 | 0,495 | 0,18 | 384,0 | 0,0 | 0,0 | 0,034 | 0,030 |
| POD + MLP · Mit Moden | 0,010 | 0,037 | 0,353 | 0,08 | 384,0 | 1,0 | 0,0 | 0,027 | 0,020 |
| POD + GPR · Direkt | 0,689 | 2,150 | 5,032 | 3,82 | 186,0 | 10,0 | 0,0 | 0,819 | 1,676 |
| POD + GPR · Skaliert | 0,107 | 0,564 | 2,567 | 0,69 | 363,0 | 2,0 | 0,0 | 0,232 | 0,321 |
| POD + GPR · 1D-Korrektur | 0,020 | 0,089 | 0,517 | 0,16 | 384,0 | 1,0 | 0,0 | 0,035 | 0,037 |
| POD + GPR · Mit Moden | 0,010 | 0,037 | 0,577 | 0,07 | 384,0 | 2,0 | 0,0 | 0,030 | 0,018 |
| GPR · Direkt | 0,530 | 1,793 | 6,428 | 3,65 | 224,0 | 3,0 | 0,0 | 0,840 | 1,285 |
| GPR · Skaliert | 0,102 | 0,572 | 2,847 | 0,64 | 367,0 | 1,0 | 0,0 | 0,233 | 0,301 |
| GPR · 1D-Korrektur | 0,014 | 0,068 | 0,511 | 0,13 | 384,0 | 0,0 | 0,0 | 0,029 | 0,023 |
| GPR · Mit Moden | 0,005 | 0,018 | 0,532 | 0,04 | 384,0 | 2,0 | 0,0 | 0,022 | 0,007 |
| 1D pur ∗ | 0,603 | 1,046 | 2,363 | 3,84 | 276,0 | 0,0 | 0,0 | 0,618 | 0,614 |
| Mittlere Korrektur ∗ | 0,181 | 0,423 | 1,646 | 1,20 | 366,0 | 1,0 | 0,0 | 0,185 | 0,236 |
| Lineare Korrektur ∗ | 0,083 | 0,298 | 0,802 | 0,71 | 384,0 | 2,0 | 0,0 | 0,089 | 0,108 |
| Gemeinsames Netz ∗ | 0,019 | 0,070 | 0,563 | 0,13 | 384,0 | 2,0 | 0,0 | 0,042 | 0,026 |
| Vier Experten ∗ | 0,023 | 0,099 | 0,573 | 0,16 | 384,0 | 3,0 | 0,0 | 0,044 | 0,031 |

### Sprungbalken

![Vier Lernkurvenfelder für Sprungbalken](figures/learning_stepped.png)

| Modell | MAPE | P95 | Max. | MAE (Hz) | Alle sechs | Invers | ≤ 0 | Eng | Extra |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| MLP · Direkt | 3,444 | 9,790 | 49,444 | 19,95 | 0,0 | 19,3 | 0,0 | 3,476 | 5,054 |
| MLP · Skaliert | 2,018 | 5,830 | 14,563 | 12,58 | 5,7 | 4,3 | 0,0 | 2,586 | 3,024 |
| MLP · 1D-Korrektur | 0,269 | 0,875 | 3,444 | 1,99 | 324,3 | 4,7 | 0,0 | 0,326 | 0,367 |
| MLP · Mit Moden | 0,176 | 0,621 | 3,080 | 1,39 | 349,0 | 6,0 | 0,0 | 0,285 | 0,284 |
| RBF mit Ridge · Direkt | 6,717 | 20,222 | 94,164 | 36,00 | 0,0 | 18,0 | 0,0 | 6,127 | 11,839 |
| RBF mit Ridge · Skaliert | 2,901 | 8,542 | 20,199 | 18,32 | 3,0 | 16,0 | 0,0 | 3,665 | 4,487 |
| RBF mit Ridge · 1D-Korrektur | 0,346 | 1,256 | 6,225 | 2,61 | 275,0 | 6,0 | 0,0 | 0,377 | 0,512 |
| RBF mit Ridge · Mit Moden | 0,242 | 0,968 | 3,270 | 1,87 | 309,0 | 6,0 | 0,0 | 0,368 | 0,340 |
| POD + MLP · Direkt | 5,954 | 15,813 | 78,188 | 32,20 | 0,3 | 37,3 | 0,0 | 5,384 | 8,774 |
| POD + MLP · Skaliert | 2,917 | 8,549 | 25,059 | 16,96 | 0,3 | 13,7 | 0,0 | 3,366 | 4,389 |
| POD + MLP · 1D-Korrektur | 0,297 | 0,914 | 3,227 | 2,20 | 316,3 | 6,0 | 0,0 | 0,365 | 0,399 |
| POD + MLP · Mit Moden | 0,216 | 0,753 | 3,502 | 1,61 | 339,7 | 8,0 | 0,0 | 0,336 | 0,358 |
| POD + GPR · Direkt | 3,524 | 9,816 | 27,417 | 18,66 | 1,0 | 21,0 | 0,0 | 3,151 | 5,393 |
| POD + GPR · Skaliert | 1,374 | 4,352 | 16,700 | 9,02 | 62,0 | 7,0 | 0,0 | 2,082 | 2,301 |
| POD + GPR · 1D-Korrektur | 0,219 | 0,810 | 2,459 | 1,60 | 328,0 | 3,0 | 0,0 | 0,270 | 0,282 |
| POD + GPR · Mit Moden | 0,096 | 0,361 | 3,598 | 0,74 | 370,0 | 7,0 | 0,0 | 0,183 | 0,153 |
| GPR · Direkt | 2,982 | 8,589 | 27,218 | 18,76 | 1,0 | 28,0 | 0,0 | 2,908 | 4,488 |
| GPR · Skaliert | 1,394 | 4,485 | 17,104 | 8,88 | 69,0 | 12,0 | 0,0 | 2,065 | 2,340 |
| GPR · 1D-Korrektur | 0,217 | 0,821 | 2,695 | 1,62 | 324,0 | 2,0 | 0,0 | 0,274 | 0,295 |
| GPR · Mit Moden | 0,075 | 0,313 | 3,446 | 0,64 | 370,0 | 9,0 | 0,0 | 0,143 | 0,121 |
| 1D pur ∗ | 0,739 | 2,316 | 5,514 | 4,34 | 147,0 | 0,0 | 0,0 | 0,777 | 0,786 |
| Mittlere Korrektur ∗ | 0,739 | 2,203 | 5,522 | 4,10 | 155,0 | 2,0 | 0,0 | 0,767 | 0,805 |
| Lineare Korrektur ∗ | 0,536 | 1,587 | 4,627 | 3,43 | 191,0 | 3,0 | 0,0 | 0,564 | 0,594 |
| Gemeinsames Netz ∗ | 0,192 | 0,576 | 2,881 | 1,35 | 369,0 | 8,3 | 0,0 | 0,250 | 0,252 |
| Vier Experten ∗ | 0,214 | 0,685 | 2,315 | 1,51 | 347,7 | 7,7 | 0,0 | 0,261 | 0,289 |

### Wie viele Trainingsbalken reichen?

Die Einträge nennen die erste untersuchte Trainingsgröße **unter** der jeweiligen mittleren MAPE im Haupttest. Ein Strich bedeutet, dass keine der fünf Größen genügte. Das Ergebnis ist deskriptiv. Es setzt weder Monotonie noch eine Garantie für spätere Einzelfälle voraus. Das reine 1D-Modell braucht keine Trainingsdaten und ist ausgelassen.

| Modell | Gl. 0,2 % | Gl. 0,3 % | Gl. 0,5 % | Gl. 1,0 % | Spr. 0,2 % | Spr. 0,3 % | Spr. 0,5 % | Spr. 1,0 % |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| MLP · Direkt | – | – | – | – | – | – | – | – |
| MLP · Skaliert | – | – | 384 | 96 | – | – | – | – |
| MLP · 1D-Korrektur | 24 | 24 | 24 | 24 | – | 384 | 96 | 24 |
| MLP · Mit Moden | 24 | 24 | 24 | 24 | 384 | 192 | 48 | 24 |
| RBF mit Ridge · Direkt | – | – | – | – | – | – | – | – |
| RBF mit Ridge · Skaliert | – | – | – | 384 | – | – | – | – |
| RBF mit Ridge · 1D-Korrektur | 24 | 24 | 24 | 24 | – | – | 96 | 24 |
| RBF mit Ridge · Mit Moden | 24 | 24 | 24 | 24 | – | 192 | 48 | 24 |
| POD + MLP · Direkt | – | – | – | – | – | – | – | – |
| POD + MLP · Skaliert | – | – | – | 96 | – | – | – | – |
| POD + MLP · 1D-Korrektur | 24 | 24 | 24 | 24 | – | 384 | 96 | 24 |
| POD + MLP · Mit Moden | 24 | 24 | 24 | 24 | – | 192 | 48 | 24 |
| POD + GPR · Direkt | – | – | – | 384 | – | – | – | – |
| POD + GPR · Skaliert | 192 | 192 | 96 | 48 | – | – | – | – |
| POD + GPR · 1D-Korrektur | 24 | 24 | 24 | 24 | – | 192 | 48 | 24 |
| POD + GPR · Mit Moden | 24 | 24 | 24 | 24 | 192 | 96 | 24 | 24 |
| GPR · Direkt | – | – | – | 192 | – | – | – | – |
| GPR · Skaliert | 192 | 96 | 96 | 24 | – | – | – | – |
| GPR · 1D-Korrektur | 24 | 24 | 24 | 24 | – | 192 | 48 | 24 |
| GPR · Mit Moden | 24 | 24 | 24 | 24 | 96 | 48 | 24 | 24 |
| Mittlere Korrektur | 24 | 24 | 24 | 24 | – | – | – | 24 |
| Lineare Korrektur | 24 | 24 | 24 | 24 | – | – | – | 24 |
| Gemeinsames Netz | 24 | 24 | 24 | 24 | 384 | 96 | 48 | 48 |
| Vier Experten | 24 | 24 | 24 | 24 | – | 96 | 48 | 24 |

## Skalierung, 1D-Korrektur und Modeninformation

Ein negativer Unterschied bedeutet, dass die zweite Variante die MAPE senkt. Die Unterschiede gelten für das Verfahren **einschließlich seiner erneuten Kandidatenwahl**. Beim Schritt von Direkt zu Skaliert ändern sich gleichzeitig Eingaben, Zielskalierung und Logarithmierung. Die weiteren Schritte ersetzen zuerst die Zielreferenz durch die 1D-Frequenz und ergänzen dann die 1D-Modenkennungen.

![Gepaarte Änderungen mit 95-%-Intervallen](figures/contrasts.png)

Jede Zeile fasst fünf Regressoren zusammen. Als statistisch auffällig gelten hier nur zweiseitige Vergleiche mit Holm-korrigiertem p < 0,05.

| Geometrie | Vergleich | Niedrigere MAPE | Auffällig niedriger | Auffällig höher |
|---|---|---:|---:|---:|
| Gleichförmiger Balken | Direkt → Skaliert | 5 | 5 | 0 |
| Gleichförmiger Balken | Skaliert → 1D-Korrektur | 5 | 5 | 0 |
| Gleichförmiger Balken | 1D-Korrektur → Mit Moden | 5 | 5 | 0 |
| Sprungbalken | Direkt → Skaliert | 5 | 5 | 0 |
| Sprungbalken | Skaliert → 1D-Korrektur | 5 | 5 | 0 |
| Sprungbalken | 1D-Korrektur → Mit Moden | 5 | 5 | 0 |

### Wie verändert der Sprung die Vorhersagefehler?

Hier bleiben Modellfamilie und Variante gleich. Je Geometrie werden die Modelle separat gewählt und angepasst. Die Differenz ist die MAPE des Sprungbalkens minus die des gleichförmigen Balkens in Prozentpunkten. Die gepaarten Intervalle sind explorativ. Geometrie, andere Trainingsziele und gegebenenfalls zusätzliche Eingaben wirken gemeinsam.

| Modell | Gleichförmig (%) | Sprung (%) | Differenz | 95-%-Intervall | Sprung besser von 384 |
|---|---:|---:|---:|---:|---:|
| MLP · Direkt | 1,237 | 3,444 | 2,207 | [2,057, 2,362] | 13 |
| MLP · Skaliert | 0,496 | 2,018 | 1,522 | [1,433, 1,613] | 4 |
| MLP · 1D-Korrektur | 0,016 | 0,269 | 0,253 | [0,240, 0,267] | 0 |
| MLP · Mit Moden | 0,009 | 0,176 | 0,167 | [0,155, 0,180] | 2 |
| RBF mit Ridge · Direkt | 2,918 | 6,717 | 3,799 | [3,389, 4,256] | 48 |
| RBF mit Ridge · Skaliert | 0,690 | 2,901 | 2,210 | [2,072, 2,356] | 10 |
| RBF mit Ridge · 1D-Korrektur | 0,030 | 0,346 | 0,317 | [0,292, 0,343] | 5 |
| RBF mit Ridge · Mit Moden | 0,009 | 0,242 | 0,232 | [0,216, 0,249] | 1 |
| POD + MLP · Direkt | 2,272 | 5,954 | 3,681 | [3,358, 4,027] | 19 |
| POD + MLP · Skaliert | 0,516 | 2,917 | 2,401 | [2,265, 2,542] | 0 |
| POD + MLP · 1D-Korrektur | 0,020 | 0,297 | 0,277 | [0,264, 0,292] | 0 |
| POD + MLP · Mit Moden | 0,010 | 0,216 | 0,206 | [0,191, 0,222] | 0 |
| POD + GPR · Direkt | 0,689 | 3,524 | 2,835 | [2,634, 3,040] | 4 |
| POD + GPR · Skaliert | 0,107 | 1,374 | 1,267 | [1,171, 1,367] | 2 |
| POD + GPR · 1D-Korrektur | 0,020 | 0,219 | 0,198 | [0,182, 0,215] | 15 |
| POD + GPR · Mit Moden | 0,010 | 0,096 | 0,087 | [0,076, 0,098] | 17 |
| GPR · Direkt | 0,530 | 2,982 | 2,451 | [2,289, 2,617] | 5 |
| GPR · Skaliert | 0,102 | 1,394 | 1,292 | [1,186, 1,405] | 5 |
| GPR · 1D-Korrektur | 0,014 | 0,217 | 0,203 | [0,187, 0,220] | 11 |
| GPR · Mit Moden | 0,005 | 0,075 | 0,069 | [0,061, 0,079] | 9 |
| 1D pur | 0,603 | 0,739 | 0,136 | [0,112, 0,159] | 208 |
| Mittlere Korrektur | 0,181 | 0,739 | 0,558 | [0,534, 0,583] | 1 |
| Lineare Korrektur | 0,083 | 0,536 | 0,453 | [0,433, 0,474] | 0 |
| Gemeinsames Netz | 0,019 | 0,192 | 0,174 | [0,165, 0,182] | 1 |
| Vier Experten | 0,023 | 0,214 | 0,191 | [0,181, 0,201] | 0 |

### Unsicherheit und Grenzen

Nur für den Haupttest bei N = 384. Eine Beobachtung ist ein vollständiges Balkenpaar. Pro Balken wird zuerst über die sechs Ränge und alle Starts gemittelt. 10.000 Bootstrap-Stichproben (Startwert 20261213) ziehen in jedem Drittel des Höhenverhältnisses jeweils 128 Paare mit Zurücklegen. Alle Verfahren und Geometrien erhalten dieselben Ziehungen. Die Grenzen entsprechen den 2,5- und 97,5-Prozent-Quantilen. Die punktweisen Intervalle erfassen die Streuung der Testfälle bei fest trainierten Modellen. Die Unsicherheit aus einer neuen Trainingsauswahl bleibt offen.

Für jeden der 30 Variantenvergleiche dient der Mittelwert der gepaarten Fehlerdifferenzen als Schätzer. Seine Varianz wird über die drei Schichten als Σ (nₕ/n)² sₕ²/nₕ geschätzt. Die zweiseitigen t-Tests verwenden Satterthwaite-Freiheitsgrade. Holm korrigiert die 30 p-Werte gemeinsam. Die Bootstrap-Intervalle sind einzeln berechnet und können daher von der korrigierten Testentscheidung abweichen. [Alle Schätzwerte und p-Werte](contrasts.csv)

## Wo entstehen die Fehler?

Für die beiden anhand der Kreuzvalidierung ausgewählten Modelle bei N = 384 zeigt die Tabelle den Haupttest. Ein Rang oder eine 1D-Familie enthält nur die betreffenden Frequenzwerte. Die Zahl der Balken und Frequenzen zählt jeden Testfall einmal. Die Zuordnung nach Familie stammt aus der 1D-Rechnung. In der Nähe einer Modenkreuzung bleibt offen, ob die 3D-Mode am gleichen Rang physikalisch identisch ist.

### Gleichförmiger Balken · GPR · Mit Moden

Rang 5 hat mit 0,014 % die höchste mittlere Rangabweichung. Unter den vertretenen Familien zeigt Torsion mit 0,014 % den größten mittleren Fehler (384 Frequenzwerte).

| Teilmenge | Balken | Frequenzen | MAPE (%) | P95 (%) | Maximum (%) |
|---|---:|---:|---:|---:|---:|
| Rang 1 | 384 | 384 | 0,001 | 0,002 | 0,009 |
| Rang 2 | 384 | 384 | 0,001 | 0,003 | 0,014 |
| Rang 3 | 384 | 384 | 0,002 | 0,002 | 0,160 |
| Rang 4 | 384 | 384 | 0,009 | 0,036 | 0,532 |
| Rang 5 | 384 | 384 | 0,014 | 0,042 | 0,528 |
| Rang 6 | 384 | 384 | 0,005 | 0,013 | 0,269 |
| Axial | 126 | 126 | 0,003 | 0,012 | 0,024 |
| Biegung y | 384 | 1008 | 0,002 | 0,005 | 0,269 |
| Biegung z | 384 | 786 | 0,005 | 0,013 | 0,528 |
| Torsion | 384 | 384 | 0,014 | 0,040 | 0,532 |

### Sprungbalken · GPR · Mit Moden

Rang 6 hat mit 0,151 % die höchste mittlere Rangabweichung. Unter den vertretenen Familien zeigt Axial mit 0,124 % den größten mittleren Fehler (53 Frequenzwerte).

| Teilmenge | Balken | Frequenzen | MAPE (%) | P95 (%) | Maximum (%) |
|---|---:|---:|---:|---:|---:|
| Rang 1 | 384 | 384 | 0,034 | 0,122 | 0,711 |
| Rang 2 | 384 | 384 | 0,025 | 0,085 | 0,509 |
| Rang 3 | 384 | 384 | 0,047 | 0,182 | 1,725 |
| Rang 4 | 384 | 384 | 0,093 | 0,321 | 2,467 |
| Rang 5 | 384 | 384 | 0,099 | 0,393 | 1,576 |
| Rang 6 | 384 | 384 | 0,151 | 0,535 | 3,446 |
| Axial | 53 | 53 | 0,124 | 0,190 | 2,161 |
| Biegung y | 384 | 953 | 0,046 | 0,180 | 3,446 |
| Biegung z | 384 | 924 | 0,082 | 0,307 | 3,374 |
| Torsion | 374 | 374 | 0,123 | 0,475 | 2,467 |
| Sprung stark | 128 | 768 | 0,111 | 0,439 | 3,446 |
| Sprung mittel | 128 | 768 | 0,066 | 0,265 | 1,767 |
| Sprung schwach | 128 | 768 | 0,046 | 0,214 | 2,080 |
| Sprung nahe Einspannung | 125 | 750 | 0,066 | 0,225 | 2,467 |
| Sprung mittig | 119 | 714 | 0,074 | 0,327 | 1,302 |
| Sprung nahe freiem Ende | 140 | 840 | 0,083 | 0,364 | 3,446 |

Sprungstärke und Position entsprechen je drei gleich breiten Abschnitten von r = h₂/h₁ zwischen 0,30 und 0,95 und α = L₁/L zwischen 0,10 und 0,90. Eine kleinere Resthöhe bedeutet einen stärkeren Sprung. [Alle Teilgruppen einschließlich der beiden Zusatztests](subgroups.csv)

### Wie eng liegen die Frequenzen im Zusatztest tatsächlich?

Die Auswahl der 48 Paare beruhte ausschließlich auf 1D-Ergebnissen. Pro Balken wird die kleinste der fünf benachbarten Frequenzdifferenzen relativ zur jeweils niedrigeren Frequenz berechnet. Die Tabelle zeigt den Median dieser Abstände in Prozent. Ein enger 1D-Abstand garantiert weder eine ebenso enge 3D-Lücke noch eine Modenkreuzung.

| Geometrie | Test | Balken | Abstand 1D (%) | Abstand 3D (%) |
|---|---|---:|---:|---:|
| Gleichförmiger Balken | Haupttest | 384 | 12,296 | 12,271 |
| Gleichförmiger Balken | Enge Frequenzabstände | 48 | 0,055 | 0,341 |
| Sprungbalken | Haupttest | 384 | 10,753 | 10,648 |
| Sprungbalken | Enge Frequenzabstände | 48 | 0,046 | 1,699 |

## Netzverfeinerung und Modenzuordnung

Für die ersten zwei Haupttestpaare je Sprungstärke und die ersten sechs Paare mit engen Frequenzabständen wurde das 3D-Netz verfeinert. Die 24 Balken ergeben 144 Ränge. Der relative Netzunterschied bezieht sich auf das feinere Netz. Die Tabelle vergleicht zunächst gleiche Ränge, danach eine eindeutige Paarung der jeweils sechs Eigenformen mit maximaler Summe der MAC-Werte (Modal Assurance Criterion). Grundlage sind volumengewichtete Verschiebungen an denselben räumlichen Punkten.

| Geometrie | Test | Ränge | Ø Rang (%) | Max. Rang (%) | Max. MAC-Zuordnung (%) | Kleinste MAC | Rangwechsel | Unklar | 1D ≠ 3D |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Sprungbalken | Enge Frequenzabstände | 36 | 0,072 | 0,272 | 0,272 | 1,000 | 0 | 0 | 2 |
| Gleichförmiger Balken | Enge Frequenzabstände | 36 | 0,027 | 0,079 | 0,079 | 1,000 | 0 | 0 | 2 |
| Sprungbalken | Haupttest | 36 | 0,052 | 0,498 | 0,498 | 1,000 | 0 | 0 | 0 |
| Gleichförmiger Balken | Haupttest | 36 | 0,029 | 0,112 | 0,112 | 1,000 | 0 | 0 | 0 |

Eine Paarung gilt als unklar bei MAC < 0,90, Vorsprung zur stärksten konkurrierenden Zuordnung < 0,10, Frequenzabstand < 0,10 %, Dominanz einer 3D-Polarisation < 0,50 oder abweichender Polarisation zwischen den Netzen. „1D ≠ 3D“ zählt unterschiedliche Familienkennungen zwischen 1D-Modell und 3D-Basisnetz am gleichen Rang. Die Wiederholung auf dem Basisnetz wich höchstens 0,0000000 % von der gespeicherten Testreferenz ab. Die Prüfung deckt nur sechs Eigenformen pro Fall ab. Zwei Netzstufen liefern einen Hinweis auf die Diskretisierungsempfindlichkeit. Ein Konvergenznachweis und eine experimentelle Validierung bleiben offen. [Einzelwerte](mesh_checks.csv) · [Eigenformen und MAC-Matrizen](mesh_modes.mat)

## Aufwand und Einsatzgrenzen

Die Zeitmessungen verwenden 384 Trainingsbalken und bei neuronalen Modellen den Startwert 42. Die Tabelle zeigt das nach Kreuzvalidierung ausgewählte Modell und die festen Kontrollen. Die Einzelzeit und die Batchzeit für 384 Balken sind getrennte Messgrößen. Ein Strich bedeutet, dass die Einzelanfrage gegenüber FEM keinen Zeitvorteil hat. Nach dem Aufwärmen wurde seriell an zwölf festen Fällen gemessen. Pro Fall gab es 30 Einzelanfragen und zwei FEM-Läufe. Der typische Zeitwert ist der Median der zwölf Fallmediane. Die Batchzeit ist der Median dreier Durchläufe. Für jedes Modell fließen die erforderlichen Vorverarbeitungsschritte aus den SI-Parametern einschließlich der gegebenenfalls nötigen 1D-Rechnung in die Vorhersagezeit ein.

### Gleichförmiger Balken

| Modell | Referenzen (s) | Suche (s) | Fit (s) | Laden (ms) | Einzel (ms) | Batch (s) | FEM (s) | KiB | Amortisation |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| GPR · Mit Moden | 965,9 | 67,15 | 8,958 | 1,57 | 0,982 | 0,198 | 0,84 | 30,4 | 11 / 91 / 1236 |
| 1D pur | 0,0 | 0,00 | 0,000 | 1,55 | 0,796 | 0,169 | 0,84 | 0,7 | 1 / 1 / 1 |
| Mittlere Korrektur | 965,9 | 0,00 | 0,000 | 1,11 | 0,637 | 0,160 | 0,84 | 0,8 | 1 / 1 / 1145 |
| Lineare Korrektur | 965,9 | 0,00 | 0,001 | 0,97 | 0,629 | 0,166 | 0,84 | 1,1 | 1 / 1 / 1145 |
| Gemeinsames Netz | 965,9 | 0,00 | 1,432 | 1,07 | 0,714 | 0,165 | 0,84 | 2,2 | 2 / 2 / 1147 |
| Vier Experten | 965,9 | 0,00 | 0,193 | 1,05 | 0,975 | 0,193 | 0,84 | 2,4 | 1 / 1 / 1146 |

### Sprungbalken

| Modell | Referenzen (s) | Suche (s) | Fit (s) | Laden (ms) | Einzel (ms) | Batch (s) | FEM (s) | KiB | Amortisation |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| GPR · Mit Moden | 906,7 | 72,44 | 12,832 | 1,58 | 0,994 | 0,196 | 0,72 | 36,8 | 18 / 118 / 1371 |
| 1D pur | 0,0 | 0,00 | 0,000 | 1,15 | 0,577 | 0,167 | 0,72 | 0,7 | 1 / 1 / 1 |
| Mittlere Korrektur | 906,7 | 0,00 | 0,001 | 1,18 | 0,681 | 0,166 | 0,72 | 0,8 | 1 / 1 / 1253 |
| Lineare Korrektur | 906,7 | 0,00 | 0,001 | 1,20 | 0,651 | 0,170 | 0,72 | 1,3 | 1 / 1 / 1253 |
| Gemeinsames Netz | 906,7 | 0,00 | 1,359 | 1,08 | 0,998 | 0,187 | 0,72 | 2,2 | 2 / 2 / 1255 |
| Vier Experten | 906,7 | 0,00 | 0,255 | 1,68 | 0,937 | 0,181 | 0,72 | 2,4 | 1 / 1 / 1254 |

Die drei Amortisationszahlen geben die Zahl der Anfragen für die ausgewiesenen Kostenstufen an. Die erste berücksichtigt Modellfit und einmaliges Laden, die zweite zusätzlich die Suche und die dritte auch die FEM-Trainingsreferenzen. Die jeweilige Summe wird durch die Zeitersparnis pro Einzelanfrage geteilt und aufgerundet. Für einen mehrfach verwendeten Referenzsatz sind das zugerechnete Gesamtkosten. Die Werte hängen von der Hardware und der Messumgebung ab. Rechenzeiten aus älteren Referenzläufen können unter anderen Bedingungen entstanden sein. [Alle Messungen](benchmark.csv) · [Aufwand je Trainingsmenge](costs.csv)

## Versuch und Datenherkunft

Verglichen werden die ersten sechs aufsteigend geordneten Eigenfrequenzen eingespannter Balken. Zwei Geometrien bilden ein Paar mit gleicher Länge L, Breite b, Anfangshöhe h₁, Elastizitätsmodul E, Querkontraktionszahl ν und Dichte ρ. Beim Sprungbalken fällt die Höhe nach dem ersten Abschnitt L₁ von h₁ auf h₂. Dabei liegt das Höhenverhältnis r = h₂/h₁ zwischen 0,30 und 0,95 und die Sprungposition α = L₁/L zwischen 0,10 und 0,90. Für den gleichförmigen Balken gilt h₂ = h₁. Alle Zielwerte stammen aus der 3D-FEM. Das günstigere 1D-Modell kombiniert Timoshenko-Biegung, Saint-Venant-Torsion und axiale Schwingungen.

Die 384 Sprungbalken im Training stammen aus den früheren FEM-Referenzblöcken. Dazu kommen die 384 passenden gleichförmigen Balken. Die vier verschachtelten Reihen umfassen 24, 48, 96 und 192 Trainingspaare. Bis N = 96 sind die vier Auswahlen einer Größe disjunkt. Bei 192 kommt jedes Paar zweimal vor. Bei 384 bleibt eine Gesamtmenge. Eine Geometrie nutzt pro Fit jeweils N Balken und 6N Zielwerte.

Der unabhängige Haupttest enthält 384 neue Paare mit je 128 Paaren pro Drittel von r. Innerhalb dieser Schichten wurden die Parameter unabhängig und gleichverteilt gezogen. Die Schichtzuordnung des gleichförmigen Balkens stammt von seinem gestuften Partner. Die gemeinsamen Parameter liegen im Haupttest in den Bereichen 0,60–1,20 m (L), 60–100 mm (b), 80–140 mm (h₁), 70–210 GPa (E), 0,25–0,35 (ν) und 2.700–8.900 kg/m³ (ρ). Der Test mit engen Abständen enthält 48 zusätzliche Paare aus einem Pool von 10.000. Die Auswahl wechselt zwischen den beiden Geometrien und nimmt jeweils das noch freie Paar mit dem kleinsten relativen Abstand benachbarter 1D-Frequenzen. Im Extrapolationstest liegt je Paar genau einer der sechs gemeinsamen Parameter um 5–10 % der Intervallbreite außerhalb seines Bereichs, vier Paare pro Parameter und Richtung. Die beiden Zusatztests werden nur deskriptiv ausgewertet.

### Was die 25 Modelle unterscheidet

| Variante | Eingaben | Lernziel je Rang |
|---|---|---|
| Direkt | L, b, h₁, E, ν, ρ und beim Sprung r, α | f(3D) in Hz |
| Skaliert | b/L, h₁/L, ν und beim Sprung r, α | ln(f(3D) · L / √(E/ρ)) |
| 1D-Korrektur | Wie skaliert | ln(f(3D) / f(1D)) |
| Mit Moden | Zusätzlich Familie und Ordnung aller sechs 1D-Ränge als Indikatoren | ln(f(3D) / f(1D)) |

Die vier Varianten verwenden jeweils MLP, RBF mit Ridge, POD + MLP, POD + GPR und GPR. MLP bezeichnet ein mehrschichtiges Perzeptron mit tanh und linearem Ausgang. Bis 256 Parametern kommt BFGS zum Einsatz, darüber L-BFGS. RBF verwendet radiale Basisfunktionen mit Maximin-Zentren oder allen unterschiedlichen Datenpunkten. GPR passt je aktivem Ziel einen Gaußprozess mit eigenen Längenskalen an. POD zerlegt die zentrierten Zielvektoren per Singulärwertzerlegung (Kandidatenränge 2, 4 und 6). Bei vollem Rang 6 ist die Basis eine Rotation. Skalierung, Entfernung konstanter Eingaben und POD beruhen auf den jeweiligen Trainingsdaten.

Fünf Kontrollen ergänzen den Vergleich. Die ersten drei verwenden die reine 1D-Frequenz, die mittlere logarithmische Korrektur oder eine lineare Ridge-Korrektur. Das gemeinsame Netz mit zwölf versteckten Neuronen und die vier Experten mit 6, 6, 3 und 2 Neuronen verarbeiten je eine Modenzeile. Die 1D-Familie weist jede Zeile fest einem Experten zu. Für eine fehlende Expertenfamilie oder eine nicht abgebildete Ordnung bleibt die 1D-Frequenz unkorrigiert. Diese beiden Modelle ändern auch die Ausgabeform. Sie isolieren den Nutzen von Modenkennungen daher weniger gut als der Vergleich der beiden letzten Vektorvarianten.

### Auswahl und Fehlerdefinition

Für jede Trainingsmenge entscheidet eine vierfache, nach Sprungstärke geschichtete Kreuzvalidierung auf ganzen Balken. An erster Stelle steht MAPE, danach P95 und schließlich die Kandidatennummer. Die neuronale Vorauswahl nutzt Start 42. Die zwei besten Kandidaten erhalten die Starts 43 und 44 und werden über alle drei Starts bewertet. Die fünf Kontrollen haben feste Einstellungen. Nach Festlegung der Modelle dient der Test nur der Auswertung.

Für jeden Frequenzrang ist der absolute relative Fehler 100 · |f̂ / f(3D) − 1|. MAPE ist das arithmetische Mittel dieser Prozentwerte. P95 ist der aufgerundete 95-%-Rang der sortierten Fehler. Für neuronale Modelle werden zunächst pro Start die Kennzahlen berechnet und dann gemittelt. Die Maxima umfassen alle Starts. Der Vergleich misst Abweichungen zur FEM und enthält keine experimentellen Messwerte.

## Nachprüfung

Die Auswertung prüft die Identität der geplanten Geometrien und Datenaufteilungen, die Schichtung der vier Validierungsfalten sowie die CV-Werte der gewählten Kandidaten. Aus den 4.406.400 vorhergesagten Frequenzen von 1.530 Modellläufen wurden alle acht Kennzahlen für 4.590 Kombinationen aus Lauf und Testmenge unabhängig von MATLAB neu berechnet und abgeglichen. Der Abgleich umfasst auch die Diagnostik nichtpositiver Frequenzen und vertauschter Ränge.

Von 18496 protokollierten Validierungszeilen waren 1 fehlgeschlagen. Unter den erfolgreichen Zeilen meldeten 2137 den kleinsten Optimierungsstatus 0 und 0 einen negativen Status. In den [1.530 abschließenden Fits](fit_status.csv) gab es 244 Werte gleich 0 und 0 negative Werte. Zeilen ohne Optimierer bleiben dabei ungezählt. Nichtpositive Werte weisen trotz berechenbarer Fehlermaße auf eine mögliche unvollständige Optimierung hin.

### Ausgeschlossene Kandidaten

Sobald ein Fold fehlschlug, schied die Konfiguration für diese Geometrie, Trainingsgröße und Auswahl aus. Die betroffenen Balken blieben in der Studie.

| Geometrie | Variante | N | Auswahl | Kandidat | Start | Fold | Fehler |
|---|---|---:|---:|---:|---:|---:|---:|
| Gleichförmiger Balken | GPR · Mit Moden | 96 | 3 | 1 | 0 | 2 | MATLAB:posdef |

### Optimierungsstatus der ausgewählten Modelle bei N = 384

Die Tabelle zählt nur die gewählte Konfiguration. Pro Fold und Start sowie pro abschließendem Start zählt jeweils der kleinste Status über alle Teilmodelle. Ein Wert ≤ 0 kennzeichnet einen Lauf ohne bestätigte Konvergenz. Berechenbare Vorhersagen dieser Läufe bleiben in den Fehlermaßen enthalten.

| Geometrie | Modell | Status ≤ 0 in der Validierung | Status ≤ 0 im abschließenden Training |
|---|---|---:|---:|
| Gleichförmiger Balken | GPR · Mit Moden | 0 von 4 | 0 von 1 |
| Sprungbalken | GPR · Mit Moden | 1 von 4 | 1 von 1 |

**Sprungbalken** · Beim ausgewählten GPR betraf dies im letzten Training die Frequenzränge 1 und 6. Das Modell blieb nach der Auswahl unverändert. Die Testfehler gelten für diese Anpassung unter den festgelegten Optimierungsgrenzen.

### Daten und Reproduktion

[Trainingsdaten](training.csv) · [Testdaten](test.csv) · [Aufteilungen](folds.csv) · [Kandidaten](parameters.csv) · [Validierung](validation.csv) · [CV-Auswahl](selected.csv)

[Vorhersagen](predictions.csv) · [MATLAB-Kennzahlen](summary_matlab.csv) · [Lernkurven](summary.csv) · [Schwellen](thresholds.csv) · [Geometrieeffekte](geometry_effects.csv)

Der Bericht lässt sich aus dem Projektordner mit `python workflows/frequency/report.py experiments/frequency_v1` erneut erzeugen. Dazu werden Python, NumPy, pandas, SciPy und Matplotlib benötigt.
