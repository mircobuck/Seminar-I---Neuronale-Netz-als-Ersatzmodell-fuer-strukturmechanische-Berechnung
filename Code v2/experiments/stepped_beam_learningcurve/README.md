# Ab wann verbessert ein Multi-Fidelity-MLP den gestuften Balken?

**Mit 96 FEM-Trainingsbalken hat das Korrekturnetz in dieser Studie erstmals in allen zwölf Läufen einen kleineren mittleren Fehler als das 1D-Modell.** Es schlägt die lineare Korrektur in elf dieser zwölf Läufe. Der mittlere Fehler beträgt 0,481 % gegenüber 0,717 % beim 1D-Balken. Mit 384 Trainingsbalken fällt er auf 0,324 %.

[MATLAB-Einstieg](../../runSteppedBeamCurve.m) · [Versuchsaufbau](../../workflows/stepped_beam/README.md) · [Ergebnistabelle](summary.csv) · [Läufe einzeln](by_run.csv)

## Lernkurve

Alle Werte in der Tabelle sind mittlere absolute relative Fehler der ersten sechs nach Frequenz sortierten Eigenfrequenzen. Die Referenzen stammen aus der 3D-FEM mit quadratischen Hexaedern. Jeder Lauf wird an denselben 96 zurückgehaltenen Balken bewertet. Der reine 1D-Balken benötigt keine Trainingsdaten.

| FEM-Trainingsbalken | Direktes MLP | Skaliertes MLP | 1D-Balken | Lineare Korrektur | Multi-Fidelity-MLP | MLP-Läufe mit geringerem Fehler als 1D |
|---:|---:|---:|---:|---:|---:|---:|
| 24  | 20,327 % | 9,953 % | 0,717 % | **0,598 %** | 0,743 % | 5 von 12 |
| 48  | 14,953 % | 6,381 % | 0,717 % | **0,571 %** | 0,670 % | 10 von 12 |
| 96  | 7,858 % | 4,137 % | 0,717 % | 0,538 % | **0,481 %** | 12 von 12 |
| 192 | 5,204 % | 3,419 % | 0,717 % | 0,527 % | **0,384 %** | 12 von 12 |
| 384 | 4,644 % | 3,138 % | 0,717 % | 0,521 % | **0,324 %** | 3 von 3 |

![Lernkurven und Streuung des Multi-Fidelity-MLP](lernkurve.png)

Die grüne Fläche zeigt die Spannweite der mittleren Fehler über die einzelnen Läufe. Bei 384 Fällen gibt es nur noch eine Trainingsauswahl und drei Netzstarts. Dadurch entfällt die Variation der Zusammensetzung. Die schmale Fläche an diesem Punkt ist kein Konfidenzintervall.

**Welchen Umfang würde ich wählen?** Bei knappem FEM-Budget sind 96 Fälle der erste überzeugende Messpunkt. Mit 192 fällt der mittlere Fehler um weitere 0,098 Prozentpunkte, und alle zwölf Läufe schlagen auch die lineare Korrektur. Die Verdopplung von 192 auf 384 bringt noch 0,060 Prozentpunkte. Für den kleinsten beobachteten Fehler sind 384 die beste Wahl. Ein genaues Minimum zwischen zwei untersuchten Stufen lässt sich nicht ableiten.

## Auswirkung der Sprungstärke

Jeweils 32 Prüfbalken liegen im unteren, mittleren oder oberen Drittel des vorab festgelegten Intervalls für r = h₂ / h₁ von 0,30 bis 0,95. Ein kleines Verhältnis bedeutet einen großen Sprung. Die Werte nach der ersten Zahlenspalte beziehen sich auf das Multi-Fidelity-MLP.

| Gruppe | 1D ohne Korrektur | 24 | 48 | 96 | 192 | 384 |
|---|---:|---:|---:|---:|---:|---:|
| Starker Sprung | 1,051 % | 0,988 % | 0,871 % | 0,670 % | 0,525 % | 0,439 % |
| Mittlerer Sprung | 0,608 % | 0,651 % | 0,624 % | 0,436 % | 0,345 % | 0,295 % |
| Schwacher Sprung | 0,493 % | 0,589 % | 0,514 % | 0,338 % | 0,282 % | 0,238 % |

Bei 48 Trainingsfällen stammt der mittlere Vorteil gegenüber dem 1D-Balken aus der Gruppe mit starken Sprüngen. Bei 96 Trainingsfällen verbessert das Netz den mittleren Fehler erstmals in allen drei Gruppen. Bei 384 Fällen gewinnt es bei 30 von 32 stark gestuften Balken gegen das 1D-Modell.

![Getrennte Lernkurven für die drei Gruppen](sprungstaerke.png)

## Wie oft sind alle sechs Frequenzen genau?

Das 95. Perzentil (P95) bezieht sich auf die einzelnen Frequenzfehler. Für die strengere Anforderung an einen ganzen Balken muss jede der sechs Frequenzen innerhalb von 1 % liegen. Die letzte Spalte zählt die Balken, für die das Multi-Fidelity-MLP im Mittel über alle Ränge und Läufe den 1D-Fehler unterbietet.

| Modell oder Trainingsumfang | P95 je Frequenz | Größter Einzelfehler | Alle sechs innerhalb 1 %, Ø von 96 | Besser als 1D |
|---|---:|---:|---:|---:|
| 1D-Balken | 2,295 % | 4,486 % | 40,0 | – |
| Multi-Fidelity, 24 | 2,275 % | 7,156 % | 26,8 | 42 |
| Multi-Fidelity, 48 | 2,083 % | 8,772 % | 33,7 | 56 |
| Multi-Fidelity, 96 | 1,500 % | 6,007 % | 54,0 | 83 |
| Multi-Fidelity, 192 | 1,202 % | 6,248 % | 69,7 | 90 |
| Multi-Fidelity, 384 | 0,983 % | 4,048 % | 77,3 | 92 |

Mit 384 Fällen beträgt das P95 je Netzstart 0,950 %, 1,019 % und 0,981 %. Im Mittel liegt es damit knapp unter 1 %. Bei den drei Netzstarts halten 78, 76 und 78 der 96 Prüfbalken die Grenze für alle sechs Frequenzen gleichzeitig ein. Die Maxima reagieren auf einzelne schwierige Geometrien und auf die Zahl der Läufe. Bis 192 umfasst das Maximum zwölf Läufe, bei 384 nur drei.

## Vergleich zur ersten 24er-Studie

In der [ersten Untersuchung](../stepped_beam_24/README.md) trainierte jede Auslassung auf 23 Balken und prüfte den übrigen. Hier bilden die ursprünglichen 24 Fälle den Anfang der ersten Trainingsauswahl. Der Test umfasst 96 andere Balken, die für alle Größen gleich bleiben. Deshalb unterscheiden sich die Zahlen der 24er-Stufe zwischen den beiden Studien.

| Trainingsumfang | 24 | 48 | 96 | 192 | 384 |
|---|---:|---:|---:|---:|---:|
| Multi-Fidelity mit der ursprünglichen, schrittweise erweiterten Auswahl | 0,837 % | 0,708 % | 0,491 % | 0,358 % | 0,324 % |
| Multi-Fidelity über alle Auswahlen | 0,743 % | 0,670 % | 0,481 % | 0,384 % | 0,324 % |

## Methode und Grenzen

Der 1D-Balken kombiniert abschnittsweise Timoshenko-Biegung in beiden Ebenen mit Torsion und Längsschwingungen. Das Multi-Fidelity-MLP lernt je Rang den Logarithmus des Verhältnisses von 3D- zu 1D-Frequenz. Das skalierte direkte MLP erhält dieselben fünf dimensionslosen Eingaben. Alle Netze haben zwölf tanh-Neuronen in einer verborgenen Schicht und sechs lineare Ausgaben. Die Konfiguration wurde vor der Auswertung festgelegt.

Bis einschließlich 192 wurden vier verschachtelte Trainingsauswahlen mit je drei Initialisierungen verglichen. Jede Auswahl wird mit den schon enthaltenen Fällen erweitert. Bei 384 steht nur eine vollständige Trainingsmenge zur Verfügung. Die Trainingsdaten überlappen sich und die Prüfbalken bleiben gleich. Die zwölf Läufe sind damit keine zwölf unabhängigen Tests auf neuen Geometrien.

Die Rangfolge der vorhergesagten Frequenzen wurde für die Auswertung nicht nachträglich korrigiert. Bei 384 Trainingsbalken lieferte das Multi-Fidelity-MLP in jedem der drei Läufe bei zwei Balken vertauschte Ränge. Die Auswertung vergleicht Frequenzränge. Die Zuordnung zu Schwingungsfamilien stammt nur aus dem 1D-Modell. Ein Vergleich der 3D-Eigenformen wäre der nächste Schritt zur Erklärung schwieriger Einzelwerte.

## Numerische Prüfungen

Bei vier [Netzverfeinerungen](mesh_checks.csv) änderten sich die sechs Referenzfrequenzen um höchstens 0,348 % gegenüber dem feineren Netz. Geprüft wurde der jeweils erste Testbalken der drei Gruppen sowie zusätzlich der Balken mit dem größten Einzelfehler bei 384 Trainingsfällen. Diese Kontrollrechnungen fließen in kein Training ein.

Der größte Multi-Fidelity-Fehler bei 384 Fällen betrifft Balken 404, Rang 5. Das MLP liefert beim Netzstart 44 einen Wert von 900,27 Hz. Die 3D-Referenz liegt im Grundnetz bei 865,25 Hz und im verfeinerten Netz bei 864,05 Hz. Die Netzverfeinerung erklärt den Fehler von 4,05 % also nicht. Die angegebene Genauigkeit bezieht sich auf das gewählte FEM-Grundnetz. Vier Stichproben begrenzen den Diskretisierungsfehler der übrigen Balken nicht.

Alle 153 Netztrainings erreichten den MATLAB-Optimierungsstatus 1. Die zwölf Tests der beiden Sprungbalkenstudien bestanden. Die Datenprüfung bestätigte 480 unterschiedliche Geometrien und die vollständige Trennung von Training und Test. Eine unabhängige Transfermatrixrechnung bestätigte alle 576 1D-Frequenzen im Prüfsatz mit einer maximalen relativen Abweichung unter 10⁻⁹.

## Reproduzieren und nachprüfen

In MATLAB im Ordner `Code v2` genügen die folgenden Aufrufe. Die bereits gespeicherten 480 Referenzen werden wiederverwendet.

```matlab
runSteppedBeamCurve("plot")       % Nur beide Diagramme
runSteppedBeamCurve("evaluate")   % Modelle neu trainieren und auswerten
runSteppedBeamCurve("checks")     % Vier verfeinerte 3D-Rechnungen
```

[3D-Referenzblöcke](references/) · [Trainingsauswahl](training_ids.csv) · [Einzelvorhersagen](predictions.csv) · [Fehler je Balken](by_beam.csv) · [Frequenzränge](by_rank.csv) · [Sprungstärken](by_step.csv) · [Optimierungsstatus](optimizer.csv)
