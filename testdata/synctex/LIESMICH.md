# Testprojekt für SyncTeX

„Über Bäume und Graphen“ ist ein kleines LaTeX-Projekt mit absichtlichen Stolpersteinen: Leerzeichen und Umlaute im Pfad, mehrere Quelldateien, römische und arabische Seitenzahlen, Formeln, Bild, Tabelle und Fußnote.

Bauen, im Ordner des Projekts:

    latexmk haupt.tex

Das erzeugt `haupt.pdf` und `haupt.synctex.gz`. Aufräumen mit `latexmk -C`. Nötig sind BasicTeX und latexmk (`/Library/TeX/texbin`).

## Sollwerte

Ein Klick auf das Wort im PDF muss zu dieser Zeile führen, geprüft mit `synctex edit`:

| Marke | Seite im PDF (Beschriftung) | Quelle |
|---|---|---|
| MARKE-EINLEITUNG | 3 (ii) | kapitel/einleitung.tex:2 |
| MARKE-FORMELN | 5 (1) | kapitel/formeln.tex:3 |
| MARKE-TABELLE | 5 (1) | kapitel/formeln.tex:24 |
| MARKE-FUSSNOTE | 5 (1) | kapitel/formeln.tex:28 |
| MARKE-BILD | 6 (2) | kapitel/formeln.tex:18 |
| MARKE-UMLAUT | 7 (3) | kapitel/größen.tex:2 |
| MARKE-SCHLUSS | 9 (5) | haupt.tex:26 |

## Vergleich mit Skim

`.vscode/settings.json` stellt in VS Code mit LaTeX Workshop Skim als Betrachter ein. Diesen Ordner (`synctex`) in VS Code öffnen, nicht den Unterordner, sonst gilt die Einstellung nicht. Dann springt „SyncTeX from cursor“ zur Stelle im PDF. Für den Rückweg in Skim unter Einstellungen → Sync die Voreinstellung für VS Code wählen und im PDF ⇧⌘-klicken.
