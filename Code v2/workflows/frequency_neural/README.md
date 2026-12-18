# Versuchsplan vom 17.12.2026 · Sechs Eigenwerte von Kragbalken

**Entscheidung.** Lohnt eine Vertiefung gegenüber dem bisherigen GPR mit Moden und dem MLP mit Moden? Für die Priorität zählt der schwerere Sprungbalken bei 384 Trainingsfällen. Wichtig sind ein niedriger mittlerer Fehler, ein verlässlicher oberer Fehlerrand und die Datenmenge. Ein Vorteil in einem einzelnen Zusatztest reicht dafür nicht. Die 1D-Rechnung bleibt bei allen hier trainierten Netzen Teil der Vorhersage.

[Ergebnisse der Erweiterung](../../experiments/frequency_neural_v1/REPORT.md) · [Bisheriger Vergleich](../../experiments/frequency_v1/REPORT.md) · [Versuchsaufbau der Hauptserie](../frequency/README.md)

## Fragen und Vergleichsmatrix

1. Kann eine gemeinsame Basis für die Ränge den Fehler gegenüber einem MLP mit sechs Ausgängen senken? Vergleich DeepONet gegen MLP und GPR.
2. Helfen die Differentialgleichungen der Ähnlichkeit im Parameterraum? Kontrollversuch PINN gegen dasselbe Netz bei ausgeschaltetem Physikterm. Zusätzlich dient das bisherige MLP mit ausschließlich dimensionslosen Eingaben als Vergleich mit exakt eingebauter Ähnlichkeit.
3. Wie ändern sich die Resultate bei wenigen Labels, bei engen Frequenzabständen, außerhalb des Trainingsbereichs und auf neuen Geometrien?

| Faktor | Festlegung |
|---|---|
| Referenz | Eingespannter Balken, 3D-Elastizität, quadratische Hexaeder, konsistente Masse, Basisnetz mit Teiler 3 |
| Geometrien | Gleichförmig und gestuft, getrennt trainiert, gemeinsame Paar-IDs |
| Messgrößen | Sechs Frequenzen in Hz nach Rang, zusätzlich λ = (2πf)² in s⁻². Keine Umsortierung oder Begrenzung der Vorhersagen. |
| Daten | Unveränderte Trainingspaare und `folds.csv` aus `frequency_v1`. N = 24, 48, 96, 192 mit je vier Auswahlen, N = 384 mit einer Auswahl |
| Auswahl | Vier gleich große, nach Sprunghöhe geschichtete Folds je Auswahl. Ganze Balken verbleiben zusammen. Standardisierung nur im Fit. Starts 42, 43, 44 |
| Kandidaten | Breite 12 oder 24. Beide werden mit allen Starts geprüft. Kleinste mittlere Validierungs-MAPE in Hz, dann mittleres P95, dann kleinere Breite. Die Kontrolle übernimmt die PINN-Breite. |
| Budget | Vollbatch-L-BFGS, höchstens 600 Iterationen und 1.800 Funktionsauswertungen je Fit, Optimalitätstoleranz 10⁻⁵. Gleiche L2-Strafe 10⁻³ auf alle Gewichte inklusive Bias. |
| Test | 384 Hauptpaare mit je 128 pro Höhenverhältnis-Drittel. 48 Paare mit engen 1D-Abständen und 48 Extrapolationspaare separat |
| Zusatzprobe | Ein festes Beispiel sowie 12 neue Paare aus demselben Parameterbereich mit Zufallsstart 20261217, je vier pro Drittel. 3D-Rechnung erst nach dem Festschreiben der Gewichte. Separate Darstellung. |
| Aufwand | Einzelfall einschließlich 1D-Lösung aus SI-Parametern. Gleiche 12 Haupttestfälle, je 30 Messungen nach Warmlauf. GPR und MLP aus den gespeicherten Modellen erneut messen. |

Die ursprüngliche Serie umfasste 5 Regressoren × 4 Varianten und 5 Kontrollen. Die Erweiterung ergänzt drei Zeilen im Zweig mit Modeninformation. Die bestehenden 25 Zeilen werden aus den archivierten Einzelprognosen nachgerechnet. Der frühere Haupttest war bei Planung bekannt. Diese explorative Wiederverwendung liefert einen direkten Vergleich auf identischen Balken. Ein unabhängiger Bestätigungstest in gleicher Größe steht aus. Die Zusatzprobe ist klein.

Als Sensitivitätsprüfung werden bei N = 384 alle 18 neuen Fits mit derselben Breite und denselben Trainingsfällen bis zu insgesamt 2.500 Iterationen fortgesetzt, bevor der Test eingelesen wird. Der Optimierer startet mit den bisherigen Gewichten und neuer L-BFGS-Historie. Diese Kontrolle mit längerem Budget ändert die Modellauswahl nicht. Für die Hauptauswertung zählen alle endlichen Lösungen mit nichtnegativem MATLAB-Status, auch bei erreichtem Iterationslimit (Flag 0). Ein Fehler im Fit stoppt die ganze Auswahl.

## Modelle und Physik

Alle neuen Netze lernen die pro Rang standardisierte Größe q = log(f₃ᴰ / f₁ᴰ). Die Vorhersage in Hz ist f₁ᴰ · exp(q). Die Ausgangswerte und Familien liefert `stepstudy.beam` mit Timoshenko-Biegung, Saint-Venant-Torsion und axialen Schwingungen. Die 1D-Kennungen bezeichnen die jeweilige Eingabe, keine Zuordnung zu nachverfolgten 3D-Eigenformen.

**DeepONet.** Das Branch-Netz erhält das zweistufige Profil in seiner exakten Parametrisierung b/L, h₁/L, h₂/h₁, α sowie ν. Auf eine tanh-Schicht folgt eine lineare Abbildung auf acht Koeffizienten. Das Trunk-Netz bildet die diskrete Abfrage aus Rang, 1D-Familie und Ordnung über binäre Kennungen und tanh auf acht Basiswerte ab. Skalarprodukt plus gemeinsamer Bias liefert die standardisierte Korrektur. Das ist eine diskrete Adaption der [Branch-Trunk-Architektur von Lu et al.](https://arxiv.org/abs/1910.03193). Sie trifft keine Aussage über unbekannte Frequenzränge, räumliche Eigenformen oder die statische Feldaufgabe aus AP 5.

**Parametrisches PINN.** Bei geometrischer Ähnlichkeit mit Faktor c, E-Modul mit Faktor a und Dichte mit Faktor d gilt in der schwachen Form der 3D-Elastizität K′ = acK und M′ = dc³M. Damit folgt aus Kφ = λMφ exakt λ′ = aλ/(dc²) und f′ = √(a/d)f/c. Die 1D-Frequenzen skalieren ebenso. Bei festem dimensionslosem Profil und ν erfüllt q deshalb drei Differentialgleichungen

∂q/∂log L = ∂q/∂log E = ∂q/∂log ρ = 0.

Das Netz erhält die dimensionslosen Eingaben mit den Modenkennungen aller sechs Ränge und zusätzlich log L, log E, log ρ. In diesen drei standardisierten Koordinaten z wird der physikalische Fehler an den Trainingspunkten analytisch differenziert. Für standardisierte Zielwerte T, Ausgaben Y, Gewichte w und N Balken gilt

`J = ½ [ ‖Y−T‖²_F / N + 10⁻³ ‖w‖² + β Σⱼ ‖∂Y/∂zⱼ‖²_F / N ]`.

Bei tanh-Aktivierungen H und Ausgangsmatrix V ergibt sich ∂Y/∂zⱼ = ((1−H²) ⊙ Wⱼ) V ohne die Bias-Zeile von V. Auch der Gradient nach Gewichten ist analytisch. β ist für das PINN vorab auf 10 gesetzt. Die Kontrolle verwendet 0 bei gleicher Breite, Initialisierung und Datenaufteilung. Damit ist der Physikterm isoliert messbar. Das [PINN-Prinzip nach Raissi et al.](https://arxiv.org/abs/1711.10561) wird hier im Parameterraum angewendet. Die Netze lösen keine räumliche Elastizitäts-PDE und benötigen weiterhin Trainingslabels. Die archivierten Tabellen enthalten keine vollständigen 3D-Eigenvektoren und Systemmatrizen. Die Zusatzprobe prüft die Ähnlichkeit auch bei veränderten Eingaben.

## Auswertung und Wiederholung

Pro Lauf zunächst den absoluten relativen Fehler in Prozent über sechs Ränge und alle Balken mitteln. P95 ist die Beobachtung an Position ⌈0,95 n⌉ der sortierten Fehler. Dann Kennzahlen über Starts und Auswahlen mitteln, den Maximalfehler über alle Einzelwerte bestimmen. Für λ gilt 100 |(f̂/f)² − 1|. Ein negativer Frequenzwert bleibt in der Hz-Auswertung und wird separat gezählt. Erfolgsquote je Lauf entspricht der Anzahl Balken mit höchstens 1 % Fehler auf jedem Rang. Es gibt keine Mittelung der Vorhersagen.

Die gepaarte Differenz ist MAPE(B) − MAPE(A) in Prozentpunkten. Nach Mittelung der Fehler über Ränge und Läufe werden 10.000 Stichproben ganzer Balken innerhalb der drei Schichten gezogen, mit Start 20261213. Die 2,5- und 97,5-Prozent-Quantile sind punktweise Intervalle, bedingt auf die trainierten Modelle. Keine Korrektur für Mehrfachvergleiche und keine Aussage über die Unsicherheit neuer Trainingsstichproben.

Aus `Code v2` mit MATLAB R2025b, Java und Optimization Toolbox. Für paralleles Training zusätzlich Parallel Computing Toolbox. Für den Bericht Python 3 mit NumPy, pandas, SciPy und Matplotlib. Bei Bedarf `FREQUENCY_PYTHON` auf die ausführbare Datei setzen.

```matlab
runFrequencyNeuralStudy("status")
assertSuccess(runtests("tests/FrequencyNeuralStudyTest.m"))
runFrequencyNeuralStudy("all",4,"frequency_neural_repeat")  % neuer Ergebnisordner
```

Der Standardordner ist `experiments/frequency_neural_v1`. Einzelphasen heißen `train` (mit Freeze), `evaluate` und `report`. Mit 0 Workern läuft das Training seriell. Ein unvollständiges Training setzt bei vollständigen Modellbündeln fort. Pro Ordner nur einen Lauf gleichzeitig starten. Bei geänderten Einstellungen einen frischen Ordner wählen. Die Dateien in `frequency_v1` werden ausschließlich gelesen. Die Prüfsummen folgen der Byte-Darstellung des lokalen Checkouts.

Das Beispiel mit L = 0,90 m, b = 0,08 m, h₁ = 0,10 m, h₂/h₁ = 0,60, α = 0,40, E = 140 GPa, ν = 0,30 und ρ = 6.000 kg/m³ lässt sich direkt in MATLAB ausprobieren. Die beiden Tabellen haben sechs Zeilen. Die Spalten enthalten das 1D-Modell, GPR, MLP, DeepONet, PINN und die Kontrolle, optional auch eine neue 3D-FEM-Rechnung. Der Aufruf lädt jeweils das erste gespeicherte Modell des Standardlaufs mit 384 Trainingsfällen. Die Zeiteinheit ist die Sekunde.

```matlab
[fHz,lambda] = compareBeamSpectrum()
x = [.90 .08 .10 .60 .40 140e9 .30 6000];
[fHz,lambda] = compareBeamSpectrum(x,true)  % einschließlich 3D-FEM
```

In `paired.csv` stehen die gepaarten Differenzen und ihre Intervalle getrennt für f und λ. Die Ähnlichkeitsprobe prüft an jedem Haupttestfall drei einzelne Änderungen (alle Längen × 1,10, E × 1,21, Dichte × 1,21) und die Kombination aus Längen- und E-Änderung. Die Fehler beziehen sich auf die nach dem exakten Gesetz skalierte ursprüngliche Modellvorhersage. Diese Diagnose misst eine andere Eigenschaft als die Genauigkeit gegenüber der 3D-FEM.
