# Seminararbeit zum Masterseminar I

[PDF lesen](main.pdf) · [LaTeX öffnen](main.tex) · [Deckblatt bearbeiten](metadaten.tex)

Die [Einleitung und Motivation](kapitel/01-einleitung.tex) orientiert sich an der
[Projektbeschreibung des Labors für Strukturmechanik und Akustik der THU](../../Projektbeschreibung/CSE_Masterseminar1_Surrogate_Models.pdf).
Für die Kapitel 2 bis 7 stehen unter `kapitel/` jeweils die Überschrift und
die zugehörige Sprungmarke bereit. Die Reihenfolge ist in `main.tex` festgelegt.

## PDF erstellen

Im Verzeichnis `Seminararbeit` die folgenden Befehle in PowerShell ausführen.
Der zweite Durchlauf aktualisiert das Inhaltsverzeichnis.

```powershell
New-Item -ItemType Directory -Force -Path build | Out-Null
pdflatex -interaction=nonstopmode -halt-on-error -file-line-error -output-directory=build main.tex
pdflatex -interaction=nonstopmode -halt-on-error -file-line-error -output-directory=build main.tex
Copy-Item -LiteralPath build/main.pdf -Destination main.pdf -Force
```

Sobald im Text Literatur zitiert wird, die beiden Bibliografiezeilen am Ende von
`main.tex` aktivieren. Dann nach dem ersten pdfLaTeX-Lauf `bibtex build/main`
und anschließend zweimal pdfLaTeX ausführen. Die Literatursammlung liegt in
`literatur.bib`.

Die Gestaltung orientiert sich an den
[Gestaltungshinweisen der Universität Ulm](https://www.uni-ulm.de/misc/corporate-design/).
Die persönlichen Angaben und der Schalter für die Arbeitsfassung stehen in
`metadaten.tex`.
