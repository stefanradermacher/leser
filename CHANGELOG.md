# Änderungen

Was sich in Leser von Version zu Version geändert hat. English version: [CHANGELOG.en.md](CHANGELOG.en.md).

## 1.2 – noch nicht veröffentlicht

### Neu

**Vom PDF zum LaTeX-Quelltext.** Ein Klick mit ⇧⌘ oder „Quelltext anzeigen“ im Kontextmenü öffnet die Stelle im Quelltext, in der richtigen Datei und Zeile. Dafür muss das Dokument mit SyncTeX übersetzt sein (Option „-synctex=1“). Den Editor wählst du in den Einstellungen unter „LaTeX“: Bleistift, Visual Studio Code, IntelliJ IDEA, PyCharm, PhpStorm, TextMate, BBEdit oder jeden anderen, der Dateien über eine Adresse öffnet.

**Vom Editor ins PDF.** Dein Editor zeigt die Zeile, in der du schreibst, in Leser, und Leser hebt sie kurz hervor. Was dafür in Bleistift, Visual Studio Code, IntelliJ IDEA, PyCharm, PhpStorm, TextMate, BBEdit oder einem anderen Editor einzutragen ist, steht zum Kopieren in den Einstellungen unter „LaTeX“. Anleitungen für Skim gelten genauso.

**Gedruckte Seitenzahlen.** Viele PDFs haben einen Umschlag oder ein Vorwort vor Seite 1, geben aber keine Seitenbezeichnungen an. Leser liest die Zahlen jetzt von den Seiten ab, auch römische: „Gehe zu Seite“, Verweise wie „siehe Seite 12“, Gliederung, Lesezeichen und Suchergebnisse richten sich danach. Erkennt Leser sie nicht, trägst du in den Dokumentinformationen ein, welche Zahl auf der aktuellen Seite steht.

**Vorschau anheften.** Die Vorschau eines Links oder einer Seitenangabe lässt sich mit der Stecknadel in ihrer Ecke oder über das Kontextmenü anheften. Sie bleibt dann in einem kleinen Fenster über dem Dokument offen, das sich verschieben und in der Größe ändern lässt; darin kannst du blättern und zoomen. Praktisch für eine Abbildung, auf die der Text immer wieder verweist.

**Verweise in geteilter Ansicht öffnen.** Ein Rechtsklick auf einen Link oder eine Seitenangabe bietet jetzt „In geteilter Ansicht öffnen“. Das Ziel erscheint in der anderen Hälfte des Fensters, und der Text, in dem du gerade liest, bleibt stehen.

### Verbessert

**Lesezeichen überstehen neue Fassungen.** Wird ein PDF neu erzeugt, etwa von LaTeX, findet Leser deine Lesezeichen und die zuletzt gelesene Stelle an ihrem Text wieder, auch wenn Seiten dazugekommen oder weggefallen sind. Das klappt auch, wenn das Dokument dabei nicht geöffnet war, solange die Datei am selben Ort liegt.

**Standard-App unter macOS 15.** macOS 15 erlaubt Apps aus dem App Store nicht, sich selbst zur Standard-App zu machen. Statt eines Knopfs, der dort nichts bewirkt, zeigen die Einstellungen jetzt, wie es im Finder geht. Wer in der Rückfrage von macOS die bisherige App behält, bekommt keine Fehlermeldung mehr.

### Behoben

- Zeigten beide Hälften der geteilten Ansicht dasselbe Dokument, gehörte das Kontextmenü immer zur zweiten. „Lesezeichen hinzufügen …“ merkte sich dann nach einem Rechtsklick in die erste Hälfte die falsche Stelle.
- Ein Verweis in ein Dokument, das schon offen war, sprang manchmal nicht zur genannten Seite.

## 1.1.2 – 26. Oktober 2026

### Verbessert

**Eigene Akzentfarbe.** Leser hat jetzt eine eigene Akzentfarbe, das Rot seines Symbols. Ist in den Systemeinstellungen unter „Erscheinungsbild“ die Akzentfarbe „Mehrfarbig“ gewählt, nehmen Knöpfe, Schalter und Auswahl in Leser diese Farbe an; bei jeder anderen Wahl bleibt es bei der Farbe des Systems.

### Behoben

- Im Sepia-Modus wirkte die Schrift unscharf. Die Seiten werden jetzt in voller Schärfe gezeichnet und nur noch getönt; der Farbton bleibt derselbe.
- Ließ macOS nicht zu, dass Leser zur Standard-App für PDFs wird, geschah nach einem Klick auf „Als Standard festlegen“ nichts. Jetzt nennt Leser den Grund und erklärt, wie es im Finder geht.

## 1.1.1 – 20. Oktober 2026

### Neu

**Werkzeuge.** Rechts in der Symbolleiste und im neuen Menü „Werkzeuge“ wählst du, was ein Ziehen mit der Maus bewirkt: Textauswahl, Rechteckige Auswahl oder Verschieben. Mit der rechteckigen Auswahl kopierst du einen Bereich der Seite als Bild. Verschieben schiebt eine Seite, die größer ist als das Fenster, mit der Hand zurecht; das geht auch jederzeit mit gehaltener Leertaste oder mit der mittleren Maustaste. Leser merkt sich das Werkzeug für neue Fenster.

**Bilder sichern.** Ein Rechtsklick auf ein Bild bietet „Bild kopieren“ und „Bild sichern unter …“. Leser nimmt das Bild so, wie es im Dokument steckt: in voller Auflösung und mit durchsichtigem Hintergrund.

### Verbessert

**Text unter Bildern.** Text lässt sich jetzt auch dort markieren, wo ein Bild über ihm liegt, etwa an seinem durchsichtigen Rand. Eine Auswahl nimmt keine Bilder mehr mit, und ein Doppel- oder Dreifachklick wählt dort Wort oder Zeile.

### Hinter den Kulissen

- Leser darf Dateien, die du im Sichern-Dialog wählst, jetzt auch schreiben; nötig für „Bild sichern unter …“. Dokumente verändert Leser weiterhin nie.
- Tests für die Werkzeuge und das Auslesen von Bildern.

## 1.1 – 3. Oktober 2026

### Neu

**Lesezeichen.** Leser merkt sich Stellen, zu denen du zurückkehren willst. Ein Lesezeichen setzt du mit ⌘D für die Stelle oben im Fenster, mit einem Rechtsklick genau an einer Stelle der Seite oder über einen Eintrag der Gliederung. Als Namen schlägt Leser die Überschrift der Stelle vor. Die Lesezeichen stehen in einem eigenen Bereich über der Gliederung, wo du sie auch umbenennen und löschen kannst, und im neuen Menü „Lesezeichen“. Den Bereich kannst du mit ⌃⌘3 ein- und ausblenden und seine Höhe ziehen; ein Doppelklick auf die Trennlinie passt sie wieder dem Inhalt an.

**Vorschau für Links.** Ruht der Mauszeiger kurz auf einem Link, zeigt Leser in einem kleinen Fenster, wohin er führt, ohne dass du die Seite verlässt. Ein Klick springt hin.

**Seitenangaben werden zu Links.** Angaben wie „siehe Seite 12“ oder „(page 359)“ verhalten sich wie Links, auch wenn das Dokument sie nicht als Links enthält: mit Vorschau und Sprung auf die genannte Seite. Leser zählt dabei die Seiten so, wie sie gedruckt sind.

**Verweise auf andere Dokumente.** Nennt ein Text eine Seite in einem anderen Dokument, etwa „(Atlas der Sterne, S. 42)“, öffnet ein Klick darauf dieses Dokument an der Seite, in einem neuen Tab oder in der zweiten Ansicht. Beim ersten Mal fragt Leser, welche Datei zu dem Titel gehört, und merkt sich das für alle Dokumente. Echte Links in andere PDF-Dateien funktionieren genauso. In den Einstellungen unter „Verweise“ stehen alle zugeordneten Dokumente; du kannst sie im Finder zeigen, eine andere Datei zuordnen oder die Zuordnung entfernen.

**Zurück und vor mit der Maus.** Die Seitentasten einer Maus, oder eine Wischbewegung auf dem Trackpad oder der Magic Mouse, bringen dich nach einem Sprung zurück an die Stelle davor und wieder hin.

**Sepia.** „Darstellung → Sepia“ tönt die Seiten wie warmes Papier, angenehmer für langes Lesen. Drucken und Kopieren bleiben davon unberührt.

**Handbuch in der App.** „Hilfe → Leser-Handbuch“ öffnet das Handbuch direkt in Leser, auf Deutsch oder Englisch und ohne Internetverbindung.

### Verbessert

**Kopieren.** Kopierter Text kommt in Absätzen an statt Zeile für Zeile, und am Zeilenende getrennte Wörter werden wieder zusammengesetzt. Fett und Kursiv bleiben erhalten. Weiße Schrift, etwa aus farbigen Überschriftbalken, wird schwarz, damit sie auf weißem Grund lesbar bleibt.

**Drucken.** Ein eigener Bereich im Druckdialog bietet Originalgröße, „Große Seiten verkleinern“ und „Auf Papierformat skalieren“ sowie das Drehen quer liegender Seiten. Voreingestellt ist jetzt die Originalgröße; bisher druckte Leser jede Seite etwas kleiner als andere Programme. Leser merkt sich die Wahl für den nächsten Druck.

**Seitenzahlen wie im Buch.** Zwischen den Blätterpfeilen steht die Seitenbezeichnung des Dokuments, etwa „xi“ oder „12“; ein Klick darauf öffnet „Gehe zu Seite“, das diese Bezeichnungen ebenfalls versteht. Der Untertitel des Fensters zeigt die Position im Dokument, etwa „11 von 300“.

**Suche ab der aktuellen Seite.** Die Suche zeigt zuerst den Treffer auf der Seite, auf der du gerade bist, oder danach, und erst dann die davor. Das lässt sich in den Einstellungen abschalten.

**Lesestelle und Lesezeichen hängen am Dokument.** Leser erkennt ein Dokument an seiner Kennung statt am Dateinamen. Die Lesestelle und die Lesezeichen bleiben so erhalten, wenn du die Datei umbenennst oder verschiebst, und eine Kopie öffnet an derselben Stelle. Bereits gespeicherte Lesestellen werden übernommen.

**Geteilte Ansicht beim Weiterlesen.** Schließt du ein Dokument in geteilter Ansicht, öffnet Leser es beim nächsten Mal wieder so, mit beiden Hälften an ihrer Stelle.

**Einstellungen in Tabs.** Die Einstellungen sind in „Allgemein“, „Darstellung“ und „Verweise“ aufgeteilt.

**Handbuch.** Das Handbuch beschreibt alle neuen Funktionen, und seine Seitenangaben führen die Verweise gleich vor.

### Behoben

- In der Gliederung waren Einträge mit Unterpunkten auf der obersten Ebene nicht mehr anklickbar.
- Ein Klick auf den bereits markierten Eintrag der Gliederung führte nicht zurück an den Anfang des Kapitels.
- Wurde Leser ohne Dokument gestartet und ein PDF im Öffnen-Dialog gewählt, öffnete sich das Fenster etwas versetzt.
- Ein Fenster, das den ganzen Bildschirm ausfüllt, wurde beim Öffnen eines weiteren Dokuments versetzt und dadurch abgeschnitten.

### Hinter den Kulissen

- Unit-Tests für die Teile mit eigener Logik, auszuführen mit `./test.sh`.
- Testdokumente mit Links zwischen zwei Dateien in `testdata/`.
- Ein Debug-Build mit eigener Kennung, der neben der installierten App laufen kann.

## 1.0 – 1. Oktober 2026

Erste Veröffentlichung im Mac App Store.
