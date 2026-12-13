# Sprungbalken – ein gemeinsames Netz oder vier physikalisch spezialisierte Experten?

**Die vier Experten senkten die MAPE von 0,324 % auf 0,208 %. Ein einziges Netz mit expliziter Angabe von Schwingungsfamilie und Modennummer erreichte 0,193 %.** Für eine möglichst kleine mittlere Frequenzabweichung würde ich das gemeinsame Netz mit Modeninformation wählen. Für die elf Testfälle mit der ersten Torsionsschwingung auf Rang 4 lagen die vier Experten vorn.

![Drei Modelle auf denselben 96 Balken und den vier Schwingungsfamilien](vergleich.png)

## Test auf 96 zurückgehaltenen Balken

| Modell | Parameter | MAPE | P95 | Maximum | Alle sechs innerhalb 1 %, Ø von 96 | Balken mit Rangvertauschungen je Start |
|---|---:|---:|---:|---:|---:|---:|
| Bisheriges Multi-Fidelity-MLP | 150 | 0,324 % | 0,983 % | 4,048 % | 77,3 | 2 / 2 / 2 |
| Vier Experten | 150 | 0,208 % | 0,675 % | 2,336 % | 88,7 | 3 / 3 / 4 |
| Gemeinsames Netz mit Modeninformation | 145 | **0,193 %** | **0,595 %** | **2,176 %** | **89,3** | 5 / 6 / 6 |

Die vier Experten und das gemeinsame Netz mit Modeninformation unterboten jeweils bei 78 von 96 Balken die mittlere Abweichung des bisherigen Netzes. Im direkten Vergleich erreichten die vier Experten bei 38 der 96 Balken die niedrigere Abweichung. Pro Balken gingen alle sechs Ränge und drei Netzstarts gleich gewichtet ein. Das gemeinsame Netz mit Modeninformation erzielte für alle drei Starts die niedrigste MAPE.

Bei beiden Varianten mit Modeninformation gab es häufiger vertauschte Ränge als beim bisherigen Netz. Bei den Vertauschungen des gemeinsamen Netzes betrug der mediane Abstand der betreffenden benachbarten FEM-Frequenzen 0,202 % der kleineren Frequenz. Die Auswertung hat keine Vorhersagen nachträglich sortiert oder abgeschnitten.

## Welche Familien profitieren?

| 1D-Zuordnung | Trainingswerte | Testwerte | Bisheriges MLP | Vier Experten | Gemeinsames Netz mit Modeninformation |
|---|---:|---:|---:|---:|---:|
| Biegung y | 947 | 236 | 0,263 % | **0,153 %** | 0,183 % |
| Biegung z | 918 | 232 | 0,341 % | 0,278 % | **0,212 %** |
| Torsion | 377 | 93 | 0,388 % | 0,162 % | **0,154 %** |
| Längsschwingung | 62 | 15 | 0,628 % | **0,293 %** | 0,300 % |

Die Zahlen zählen Frequenzen. Ein Balken kann mehrere Frequenzen derselben Familie liefern. Die besonders auffällige Teilgruppe mit der 1D-Zuordnung T1 auf Rang 4 umfasst elf Testbalken. Dort sank die MAPE von 1,369 % auf 0,280 % bei den Experten und 0,437 % beim gemeinsamen Netz. Die Teilgruppe wurde bereits bei der Untersuchung des bisherigen Testfehlers identifiziert. Diese Beobachtung ist explorativ.

## Kontrolle auf den Trainingsbalken

Vier zusammenhängende Gruppen zu je 96 Balken bilden die Validierungsteile innerhalb der 384 Trainingsfälle. Jede Geometrie wurde in genau einem Durchgang zurückgehalten. Für die übrigen 288 Balken wurden Skalierung und Netze jeweils neu angepasst. Das Verfahren wurde vor der Ergebnisauswertung festgelegt und diente keiner Hyperparametersuche.

| Modell | Gruppe 1 | Gruppe 2 | Gruppe 3 | Gruppe 4 | Mittlere MAPE | Mittleres P95 |
|---|---:|---:|---:|---:|---:|---:|
| Bisheriges MLP | 0,364 % | 0,329 % | 0,343 % | 0,344 % | 0,345 % | 1,144 % |
| Vier Experten | 0,213 % | 0,203 % | 0,238 % | 0,210 % | 0,216 % | 0,697 % |
| Gemeinsames Netz mit Modeninformation | 0,191 % | 0,202 % | 0,217 % | 0,214 % | 0,206 % | 0,615 % |

Beide neuen Ansätze unterboten das bisherige Netz in allen vier Gruppen. Die Aufteilung auf vier Experten brachte gegenüber dem gemeinsamen Netz in einer von vier Gruppen einen Vorteil. Der Abstand zwischen den beiden neuen Verfahren ist kleiner als ihr jeweiliger Abstand zum bisherigen Netz.

## Aufbau und Reproduzierbarkeit

Alle Modelle verwenden die fünf dimensionslosen Größen b/L, h₁/L, h₂/h₁, α und ν. Aus dem [1D-Modell](../../workflows/stepped_beam/+stepstudy/beam.m) kommen die sechs sortierten Frequenzen und Kennungen wie By2 oder T1. Ziel je Rang ist log(f₃ᴰ/f₁ᴰ). Die Vorhersage in Hz ergibt sich aus der 1D-Frequenz mal der Exponentialfunktion der vorhergesagten Korrektur. Das bisherige Netz liefert sechs Korrekturen in einem Aufruf. Beide neuen Varianten liefern eine Korrektur je Frequenz.

| Teilnetz | Aufbau | Trainierbare Parameter inklusive Bias |
|---|---|---:|
| Bisheriges MLP | 5–12–6 | 150 |
| Gemeinsames Netz mit Modeninformation | 10–12–1 | 145 |
| Experte By | 7–6–1 | 55 |
| Experte Bz | 7–6–1 | 55 |
| Experte T | 6–3–1 | 25 |
| Experte A | 5–2–1 | 15 |

Das gemeinsame Netz ergänzt die fünf Eingaben um Indikatoren für die zweite und dritte Schwingung innerhalb der Familie und drei Indikatoren für Bz, T und A. Die erste Schwingung und By sind die Referenzkategorien. Bei den Experten wählt die 1D-Familie für jeden Rang genau ein Netz aus. Diese Zuordnung ist fest und hat keine trainierbaren Parameter. Die Biegeexperten erhalten beide Ordnungsindikatoren, der Torsionsexperte nur den zweiten und das axiale Netz nur die fünf Grundeingaben. Unter den Trainingswerten kommt T2 nur einmal vor. Im Validierungsdurchgang, der diesen Fall zurückhält, ist der T2-Indikator im Training durchgehend null.

Alle Netze arbeiten mit einer tanh-Schicht und linearen Ausgaben. Die fünf kontinuierlichen Eingaben und die logarithmischen Ziele je Frequenzrang werden nur anhand der jeweiligen Trainingsbalken standardisiert. Die binären Indikatoren bleiben 0 oder 1. Der [BFGS-Kern](../../workflows/stepped_beam/+stepstudy/fitStandardizedMlp.m) dividiert die Summe der quadratischen Fehler für alle Teilnetze durch dieselbe Zahl an Trainingsbalken. So ist die Summe der vier Expertenziele wie beim Einzelnetz normiert. Die L2-Strafe beträgt 0,001 einschließlich Bias. Pro Fit gelten maximal 2.500 Iterationen und 7.500 Funktionsauswertungen.

Die Starts 42, 43 und 44 dienen als Basis. Für By, Bz, T und A werden jeweils 0, 1.000, 2.000 und 3.000 addiert. Die Gewichte unterscheiden sich zwischen den Architekturen. Alle 90 Einzelnetze der fünf Aufteilungen beendeten BFGS mit Status 1. Die MAPE mittelt 576 absolute relative Fehler je Lauf in Prozent. P95 ist der 548. kleinste Wert je Lauf. MAPE und P95 werden anschließend über die drei Starts gemittelt, das Maximum umfasst alle Starts.

**Grenzen.** Schwingungsfamilie und Nummer stammen aus der 1D-Rechnung. Das Ziel bleibt die 3D-Frequenz am jeweiligen Rang. Bei Modenkreuzungen ist die physikalische Identität ohne 3D-Eigenformen offen. Der Testdatensatz war aus der Vorstudie bekannt. Die Kreuzvalidierung ergänzt die Aussage, eine unabhängige Bestätigung auf neuen Geometrien steht aus. Der Vergleich zum bisherigen Modell ändert zugleich die Eingaben und die Ausgabeform. Er isoliert daher den Effekt einzelner Eingaben nicht.

## Dateien

Die BFGS-Vorhersagen des bisherigen Modells stimmten bis auf 5,1 · 10⁻¹² Hz mit der [Lernkurve](../stepped_beam_learningcurve/README.md) überein. Eine eigenständige Rekonstruktion aus den gespeicherten Gewichten bestätigte alle 25.920 Vorhersagen der fünf Aufteilungen mit einer maximalen Abweichung unter 1,1 · 10⁻¹¹ Hz. Die FEM-Referenzblöcke wurden nur gelesen.

In MATLAB aus dem Ordner `Code v2` mit `run("studies/stepped_beam_experts/runStepExperts.m")` wiederholen. Die Tabellen und Modelle dieses Versuchs werden ersetzt. Die Grafik entsteht mit `python studies/stepped_beam_experts/plot_experts.py`. In der Vorhersagetabelle bezeichnet `fold=0` den Test, 1 bis 4 die Kreuzvalidierung. In `models.mat` liegt der Modellzustand unter `fits{fold+1,seed-41}`.

[MATLAB-Code](../../studies/stepped_beam_experts/runStepExperts.m) · [Testläufe](by_run.csv) · [Familien](by_family.csv) · [Kreuzvalidierung](cross_validation.csv) · [Vorhersagen](predictions.csv) · [Trainierte Modelle](models.mat)
