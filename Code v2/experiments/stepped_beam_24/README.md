# Lohnt sich ein Multi-Fidelity-MLP am Sprungbalken?

**Bei starken Höhensprüngen hilft es in dieser Stichprobe.** Für die acht stärksten Sprünge sinkt der mittlere absolute relative Fehler der ersten sechs Eigenfrequenzen von **1,43 % auf 1,04 %**. Bei mittleren und schwachen Sprüngen verschlechtert die Korrektur den Mittelwert. Über alle 24 Balken erzielt die lineare Korrektur mit **0,68 %** den kleinsten mittleren Fehler.

[Versuchsaufbau und MATLAB-Aufrufe](../../workflows/stepped_beam/README.md) · [Einzelvorhersagen](predictions.csv) · [3D-Referenzen](references.csv)

## Vergleich auf zurückgehaltenen Balken

Die Studie umfasst 24 einseitig eingespannte Balken mit einem symmetrischen Höhensprung. Für jeden Prüfbalken wurden beide direkten Netze und das Korrekturnetz auf den anderen 23 Balken trainiert. Alle sechs Frequenzen des Prüfbalkens blieben dabei unbekannt. Die 1D-Rechnung verwendet abschnittsweise Timoshenko-Biegung in beiden Ebenen sowie Torsions- und Längsschwingungen. Das Multi-Fidelity-MLP lernt je Rang den Logarithmus des Verhältnisses von 3D- zu 1D-Frequenz.

| Verfahren | Mittlerer Fehler | P95 | Größter Fehler | Besser als 1D je Balken |
|---|---:|---:|---:|---:|
| Direktes MLP mit acht Eingaben | 31,40 % | 93,30 % | 287,35 % | 0 von 24 |
| Direktes MLP mit physikalischer Skalierung | 12,37 % | 27,59 % | 67,72 % | 0 von 24 |
| 1D-Balken ohne Training | 0,79 % | 2,56 % | 5,41 % | – |
| **Multi-Fidelity-MLP** | **0,86 %** | **2,63 %** | **4,23 %** | **8 von 24** |
| Mittlere Korrektur je Rang | 0,85 % | 2,21 % | 5,13 % | 10 von 24 |
| **Lineare Korrektur** | **0,68 %** | **1,74 %** | **3,52 %** | **18 von 24** |

Der mittlere Fehler (MAPE) gewichtet alle 144 Frequenzen je Netzstart gleich. MAPE und P95 sind Mittelwerte der drei getrennten Auswertungen. Der größte Fehler ist das Maximum über alle Starts. Pro Balken werden die Fehler über sechs Ränge und drei Starts gemittelt. Die [Ergebnisse je Start](by_seed.csv) zeigen beim Multi-Fidelity-MLP eine MAPE zwischen 0,80 % und 0,95 %. Alle 216 Optimierungen endeten mit dem MATLAB-Status 1.

![Mittlerer Fehler der sechs Modelle und Verlauf nach Frequenzrang](vergleich.png)

**Warum der hohe Fehler des direkten MLP wichtig ist.** Es lernt die sechs Frequenzen in Hz aus acht Eingaben mit 23 Trainingsbeispielen. Bei zwölf der 432 Einzelvorhersagen über alle Starts liefert es unphysikalische, negative Werte. Das skalierte MLP verwendet dieselben fünf dimensionslosen Eingaben und dieselbe Netzarchitektur wie das Multi-Fidelity-MLP. Das senkt den Fehler deutlich, die 1D-Frequenzen als Ausgangspunkt bringen den größten Zugewinn. Die Zahlen gelten für diese festen Netzkonfigurationen. Eine allgemeine Grenze für direkte Netze lässt sich daraus nicht ableiten.

## Was ändert der Sprung?

Zu jedem Balken wurde als separate Kontrolle der gleiche Balken mit durchgehend großer Höhe h₁ berechnet. Länge, Breite, Material und Einspannung bleiben gleich. Bei **10 von 24** Paaren wächst der mittlere 1D-Fehler durch den Sprung. Der Mittelwert steigt von 0,61 % auf 0,79 %, der maximale Einzelfehler von 1,93 % auf 5,41 %. Die Kontrollen sind aus dem Training ausgeschlossen.

Die folgende Gruppierung erfolgt nach der Auswertung. Jede Zeile enthält acht Balken, sortiert nach dem Höhenverhältnis r = h₂ / h₁. Die beiden 1D-Spalten beziehen sich jeweils auf die passende 3D-Geometrie. Beide Korrekturen gelten für den gestuften Balken.

| Sprung | r im Datensatz | 1D ohne Sprung | 1D mit Sprung | Multi-Fidelity-MLP | Linear | MLP besser als 1D mit Sprung |
|---|---:|---:|---:|---:|---:|---:|
| Stark | 0,316–0,516 | 0,65 % | 1,43 % | 1,04 % | 1,00 % | 6 von 8 |
| Mittel | 0,523–0,715 | 0,60 % | 0,52 % | 0,91 % | 0,59 % | 0 von 8 |
| Schwach | 0,754–0,945 | 0,56 % | 0,42 % | 0,63 % | 0,44 % | 2 von 8 |

Bei allen acht starken Sprüngen wird die 1D-Näherung gegenüber dem jeweiligen ungestuften Kontrollfall schlechter. Das MLP verringert den mittleren Fehler dieser Gruppe um 27 %. Der Effekt tritt bei allen drei Netzstarts auf. Die Einteilung in Drittel ist explorativ und liefert noch keinen belastbaren Grenzwert für den Einsatz des MLP.

![Mittlere Fehler je Balken und Gruppe, nach Höhenverhältnis geordnet](sprunghoehe.png)

## Wo die Korrektur greift

Bei der ersten Frequenz sinkt der mittlere Fehler von 0,75 % auf 0,42 %, bei der zweiten von 0,78 % auf 0,53 %. Am sechsten Rang steigt er von 0,64 % auf 1,40 %. Zwei Beispiele aus den [Einzelvorhersagen](predictions.csv) verdeutlichen den Unterschied.

- **Balken 15, Rang 4.** Die 3D-FEM liefert 1 071,64 Hz, der Balken 1 129,65 Hz. Der größte 1D-Fehler der Studie fällt mit dem MLP von 5,41 % auf durchschnittlich 1,11 %.
- **Balken 16, Rang 6.** Die 3D-FEM liefert 860,08 Hz, der Balken 855,48 Hz. Das MLP verändert den bereits guten Wert zu stark. Der Fehler steigt von 0,53 % auf durchschnittlich 3,13 %.

Die Auswertung vergleicht aufsteigende Frequenzränge. Die zugehörigen Schwingungsformen können wechseln. Ein Beispiel ist Rang 4, wo das 1D-Modell je nach Geometrie Biegung oder Torsion zuordnet. Bei einem der 72 Multi-Fidelity-Prüfläufe sind zwei vorhergesagte Frequenzen vertauscht. Alle Modelle wurden ohne nachträgliche Sortierung ausgewertet.

## Numerische Qualität und Grenzen

- Die [Netzprüfungen](checks.csv) für die Fälle 8, 12 und 17 ergeben maximale Änderungen von 0,351 %, 0,046 % und 0,049 % gegenüber einem feineren 3D-Netz. Für Fall 12 weicht ein unabhängig erzeugtes Tetraedernetz der MATLAB PDE Toolbox maximal 0,105 % vom verwendeten Hexaedernetz ab. Für drei ungestufte Fälle aus dem bisherigen Projekt liegt die Abweichung unter 0,20 %.
- Der Wechsel von zwölf auf sechzehn Ritz-Polynome je Abschnitt verändert die sechs 1D-Frequenzen um weniger als 0,000001 %. Eine zusätzliche Transfermatrixrechnung bestätigte alle 144 Frequenzen mit einer maximalen relativen Differenz unter 10⁻⁹. Die 117 MATLAB-Tests in `Code v2/tests` bestanden inklusive der sieben neuen Tests.
- Die Referenz ist eine diskretisierte 3D-Rechnung. Die Netzprüfungen erlauben keine allgemeine Fehlergrenze für alle Geometrien. Kleine Unterschiede zwischen Korrekturverfahren verdienen daher Zurückhaltung. Die Auslassungsvalidierung mit 24 Geometrien zeigt weder eine minimale Trainingsgröße noch eine gesicherte Rangfolge auf neuen Geometrien.

## Konsequenz für das Seminar

Für die sechs Frequenzen zusammen ist die lineare Korrektur die stärkste einfache Referenz. Die interessante Anschlussfrage lautet, ob das MLP den Vorteil bei ausgeprägten Sprüngen auf neuen Fällen behält. Dafür würde ich die bereits trainierten Modellvarianten vorab festlegen, neue starke Sprünge mit unterschiedlichen Positionen zurückhalten und zugleich die Schwingungsfamilien anhand der 3D-Eigenformen prüfen. Ein kleines, stärker regularisiertes Korrektur-MLP lässt sich dann gezielt mit der linearen Korrektur vergleichen.

## Dateien

[Zusammenfassung](summary.csv) · [Netzstarts](by_seed.csv) · [Balken](by_beam.csv) · [Frequenzränge](by_rank.csv) · [Optimierungsstatus](optimizer.csv) · [Paare mit und ohne Sprung](paired_control.csv) · [Numerische Prüfungen](checks.csv) · [MATLAB-Einstieg](../../runSteppedBeamStudy.m)
