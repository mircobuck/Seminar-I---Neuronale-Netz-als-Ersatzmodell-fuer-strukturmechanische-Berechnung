# Kragbalken mit zentrischem Höhensprung

[Ergebnisse der 24er-Studie](../../experiments/stepped_beam_24/README.md) · [Einstieg](../../runSteppedBeamStudy.m) · [Tests](../../tests/steppedBeamTest.m)

## Erweiterung auf 384 Trainingsbalken

Die [Lernkurve](../../experiments/stepped_beam_learningcurve/README.md) verwendet dieselben physikalischen Modelle und Lernverfahren. Die ursprüngliche Auslassungsstudie bleibt separat. In MATLAB aus `Code v2` starten.

```matlab
runSteppedBeamCurve("plot")         % Beide Diagramme aus Ergebnistabellen zeichnen
runSteppedBeamCurve("evaluate")     % Alle Netze mit den gespeicherten FEM-Daten neu fitten
runSteppedBeamCurve("checks")       % FEM-Netz ausgewählter Prüfbalken verfeinern
runSteppedBeamCurve("generate",3)   % Fehlende FEM-Blöcke mit bis zu drei Workern rechnen
runSteppedBeamCurve("all")          % Fehlende Blöcke seriell ergänzen und neu auswerten
assertSuccess(runtests("tests/steppedBeamCurveTest.m"))
```

Die [neue Studie](../../runSteppedBeamCurve.m) liest die 24 ursprünglichen FEM-Referenzen als ersten Block ein, wenn sie vorliegen. Weitere Blöcke werden in `experiments/stepped_beam_learningcurve/references` gespeichert. Jeder Block wird anhand des Versuchsplans sowie der Frequenzen, des Volumens und der Eigenpaarresiduen geprüft. Für die parallele Erzeugung ist die Parallel Computing Toolbox erforderlich. Der Standardaufruf ohne Worker und die Auswertung der gespeicherten Daten laufen seriell. Der Code setzt die Anzahl der Rechenthreads während des Netztrainings auf eins und stellt sie anschließend wieder her.

Die 384 Trainingsbalken sind 16 unabhängige Latin-Hypercube-Blöcke mit jeweils 24 Fällen und Startwerten 20261212 bis 20261227. Der separate Prüfsatz mit Startwert 73196 enthält 96 Balken aus demselben Parameterraum. Das Intervall für das Höhenverhältnis wird vorab in drei gleich breite Teile geteilt. Damit enthält jeder Trainingsblock acht und der Prüfsatz 32 Fälle je Gruppe. Die vier Dateien für die Prüfbalken bilden zusammen einen einzigen Versuchsplan.

Die vier [verschachtelten Auswahlen](+stepstudy/curveSplits.m) beginnen bei den Trainingsbalken 1, 97, 193 und 289. Beim Überschreiten von 384 wird bei 1 fortgesetzt. Jede Erweiterung enthält alle bisherigen Trainingsfälle der jeweiligen Auswahl. Bis einschließlich 96 sind die vier Auswahlen innerhalb einer Größe disjunkt. Bei 192 kommt jeder Trainingsbalken in zwei Auswahlen vor. Bei 384 erfolgt das Training auf der vollständigen Menge einmal je Netzstart. Alle Fits verwenden dieselben 96 Prüfbalken. Die Modellkonfigurationen sind über alle Größen fest.

Die primäre Kennzahl ist der mittlere absolute relative Fehler über 576 Frequenzen je Lauf, anschließend gemittelt über Auswahlen und Netzstarts. P95 bezeichnet den 548. der 576 sortierten relativen Fehler in einem Lauf. Der größte Fehler ist das Maximum über alle Läufe. Für den Vergleich je Balken werden die absoluten relativen Fehler über alle sechs Frequenzränge und Läufe gemittelt. Die [Auswertung](+stepstudy/curveMetrics.m) prüft, dass alle Läufe dieselben Referenzwerte verwenden.

## Ursprüngliche 24er-Studie ausführen

In MATLAB im Ordner `Code v2` einen der folgenden Aufrufe wählen. Die Phasen überschreiben ihre eigenen Dateien unter `experiments/stepped_beam_24`. Die vorhandenen Studien bleiben getrennt.

```matlab
runSteppedBeamStudy("evaluate") % Netze neu trainieren und Grafik zeichnen, 3D-Daten aus CSV
runSteppedBeamStudy("plot")     % Nur die Grafik aus den Tabellen erzeugen
runSteppedBeamStudy("generate") % Nur die 24 3D-Referenzen neu berechnen
runSteppedBeamStudy("checks")   % Netzverfeinerung und Vergleich mit Tetraedern
runSteppedBeamStudy("paired")   % Vergleich an denselben Balken ohne Höhenänderung
runSteppedBeamStudy("all")      % Vollständiger Durchlauf
assertSuccess(runtests("tests/steppedBeamTest.m"))
```

Entwickelt unter MATLAB R2025b. Das Training braucht die Optimization Toolbox für `fminunc`, das Stichprobendesign die Statistics and Machine Learning Toolbox für `lhsdesign` und der unabhängige Tetraedertest die Partial Differential Equation Toolbox. Die 3D-Berechnung in `solid.m` benutzt dünn besetzte MATLAB-Matrizen. Die verfeinerten Netze benötigen am meisten Arbeitsspeicher. Nach einer Änderung des Designs alle Phasen mit `"all"` erneuern.

## Geometrie und Lastfall

Ein gerader Rechteckbalken der Länge L ist an der gesamten Stirnfläche bei x = 0 eingespannt. Alle übrigen Flächen sind frei. Die Breite b bleibt konstant. Der erste Abschnitt hat die Höhe h₁, der zweite die Höhe h₂ = r h₁. Die Mittellinie verläuft durch beide Schwerpunkte, die Schultern liegen oben und unten. Der Sprung liegt bei x = α L. Betrachtet werden freie, ungedämpfte Schwingungen ohne Vorspannung bei isotroper, linearer Elastizität.

| Eingabe | Bereich des Versuchsplans |
|---|---:|
| L | 0,60 bis 1,20 m |
| b | 60 bis 100 mm |
| h₁ | 80 bis 140 mm |
| r = h₂ / h₁ | 0,30 bis 0,95 |
| α = L₁ / L | 0,10 bis 0,90 |
| E | 70 bis 210 GPa |
| ν | 0,25 bis 0,35 |
| ρ | 2 700 bis 8 900 kg/m³ |

Die Eingabereihenfolge entspricht der Tabelle. Im Code und in der CSV gelten SI-Einheiten. Die 24 Kombinationen stammen aus einem Latin Hypercube mit Maximin-Kriterium und Startwert 20261212. Die drei Materialkennwerte variieren unabhängig, die Kombinationen repräsentieren daher keine Werkstoffliste.

## Zwei physikalische Modelle

- **3D-Referenz** in [solid.m](+stepstudy/solid.m). Beide Teilkörper bestehen aus konformen quadratischen Hexaedern mit 27 Knoten. Die vollständige gemeinsame Fläche benutzt identische Knoten. Das Netz wird an der Einspannung und beidseits des Sprungs in Längsrichtung verfeinert. Die Elementintegrale entstehen aus exakten eindimensionalen Integralen quadratischer Formfunktionen per Kronecker-Produkt. Aus der dreidimensionalen isotropen Steifigkeit und der konsistenten Masse liefert `eigs` die kleinsten sechs Eigenwerte. Die Frequenz in Hz ist die Quadratwurzel des Eigenwerts geteilt durch 2π. Das Zielmaß des Grundnetzes ist min(b,h₁)/3 und das des Kontrollnetzes min(b,h₁)/5. Die dünne Seite erhält mindestens zwei Elemente über die Höhe.
- **1D-Näherung** in [beam.m](+stepstudy/beam.m). Beide Abschnitte verwenden ihre eigenen Querschnittswerte. Timoshenko-Biegung um beide Achsen beinhaltet Schub mit Faktor 5/6 und Rotationsträgheit. Hinzu kommen Saint-Venant-Torsion mit Rechteck-Torsionskonstante sowie Längsschwingungen. Die Felder sind an der Stufe stetig. Kräfte und Momente koppeln über das gemeinsame Variationsproblem. Der Ritz-Ansatz verwendet pro Feld und Abschnitt zwölf integrierte Legendre-Polynome. Eine örtliche 3D-Verwölbung am Sprung oder an der Einspannung hat das Balkenmodell nicht.

Beide Modelle liefern die sechs kleinsten Frequenzen in aufsteigender Reihenfolge. Das Ziel ist der Frequenzrang. Die Bezeichnungen By, Bz, T und A geben die vom **1D-Modell** geschätzte Schwingungsfamilie an. Bei einer Kreuzung kann derselbe Rang die Schwingungsfamilie wechseln. Es erfolgt kein Abgleich mit den dreidimensionalen Eigenformen.

## Vorhersage und Auswertung

Jeder der 24 Balken wird einmal vollständig zurückgehalten. Für eine Vorhersage werden ausschließlich die übrigen 23 FEM-Vektoren genutzt. Das gilt auch für die Mittelwerte und Standardabweichungen der Eingaben und Ziele. Die 1D-Lösung ist für einen neuen Balken allein aus seinen Eingaben verfügbar.

| Modell | Eingaben und Lernziel |
|---|---|
| 1D-Balken | Unveränderte Balkenfrequenzen, ohne Training |
| Direktes MLP | Alle acht Eingaben, sechs Frequenzen in Hz |
| Skaliertes MLP | Fünf Eingaben b/L, h₁/L, r, α und ν. Ziel ist log(f₃ᴰ / s) mit s = √(E/ρ) / L |
| Multi-Fidelity-MLP | Dieselben fünf Eingaben. Ziel je Rang ist log(f₃ᴰ / f₁ᴰ). Die Vorhersage ergibt sich aus f₁ᴰ mal der Exponentialfunktion der vorhergesagten Korrektur |
| Mittlere Korrektur | Konstanter Mittelwert des logarithmischen Verhältnisses je Rang |
| Lineare Korrektur | Lineare Regression mit denselben fünf standardisierten Eingaben und demselben Korrekturziel, Ridge-Parameter 0,001 |

Alle Netze besitzen eine verborgene Schicht mit zwölf tanh-Neuronen und sechs lineare Ausgaben. Optimiert wird der halbe mittlere quadratische Fehlervektorbetrag plus die halbe L2-Strafe mit Faktor 0,001 für Gewichte und Bias. BFGS arbeitet mit analytischem Gradienten und maximal 2 500 Iterationen. Die Netzstarts 42, 43 und 44 sind vorgegeben. Die beiden Netze mit fünf Eingaben starten je Durchlauf mit identischen Gewichten. Für die berichteten Zahlen werden keine Starts ausgewählt und keine Vorhersagen nachträglich sortiert oder abgeschnitten.

Der absolute relative Fehler ist 100 · |f̂ / f₃ᴰ − 1|. Pro Start entstehen 24 × 6 = 144 Fehlerwerte. MAPE, Median und P95 werden erst je Start berechnet und dann über die drei Starts gemittelt. P95 bezeichnet den 137. Wert der aufsteigend sortierten 144 Fehler. Der größte Fehler ist das Maximum aller Starts. P95 des Balkenmaximums verwendet zuerst das Maximum der sechs Ränge und dann den 23. Wert der sortierten 24 Balkenmaxima. Modellvergleiche pro Balken verwenden den Mittelwert über sechs Ränge und drei Starts. Die wiederholten Starts ergeben keine zusätzlichen unabhängigen Prüfbalken.

Die ungestuften Vergleichsrechnungen, feineren Netze und Tetraederkontrollen gehen in kein Training ein. [predictOne.m](+stepstudy/predictOne.m) erhält pro Trainingslauf die Daten einer Auslassung. [evaluate.m](+stepstudy/evaluate.m) fasst die zurückgehaltenen Vorhersagen zusammen.
