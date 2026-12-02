# Leser für das iPad – Plan

Stand: 26. Oktober 2026. Noch nichts davon ist gebaut; dieses Dokument hält die Überlegungen fest, auf denen wir aufbauen wollen.

## Ziel

Leser auch auf dem iPad, mit einer eigenen Bibliothek und einer Volltextsuche über alle Dokumente, ähnlich wie PDF Expert, aber im Sinne von Leser: kostenlos, ohne Datensammlung, nur mit Apple-Frameworks.

- Dokumente, die einmal in iCloud liegen, stehen auf allen iPads zur Verfügung, ohne sie auf jedem Gerät einzeln einzurichten.
- Ordner und einzelne Dateien lassen sich von der Suche ausnehmen.
- Es gibt mehrere Suchbereiche, etwa „Regelwerke“ und „Abenteuer“.
- Verweise wie „(GM Core, S. 42)“ finden ihr Dokument in der Bibliothek selbst, statt nach der Datei zu fragen.

## Projektaufbau

Kein eigenes Projekt, sondern ein zweites Ziel im Leser-Projekt:

- **LeserKit:** ein lokales Swift-Paket im Repo mit der Logik ohne Mac-Bezug.
- **Leser (Mac):** die bestehende App mit AppKit, setzt auf LeserKit auf.
- **Leser (iPad):** neue Oberfläche mit SwiftUI und UIKit, setzt ebenfalls auf LeserKit auf.

Kein Mac Catalyst: Die Mac-App würde sonst wie eine iPad-App wirken.

Im App Store eine App für beide Plattformen (Universal Purchase, dieselbe Bundle-ID `com.stefanradermacher.leser`). Die Trinkgelder gelten für beide.

### Was sich übernehmen lässt

PDFKit gibt es auf dem iPad mit fast derselben Schnittstelle. Leser hat rund 7.500 Zeilen; gut ein Drittel ist Logik, die mit wenig Anpassung nach LeserKit wandern kann:

| Teil | Datei | Anpassung |
|---|---|---|
| Seitenangaben und Verweise auf andere Dokumente | `PageReferences.swift` | kaum |
| Absätze beim Kopieren | `ParagraphText.swift` | Schriften: `NSFont` → plattformneutral |
| Dokumentkennung | `DocumentKey.swift` | keine |
| Lesezeichen und Lesestellen | `Bookmarks.swift`, Teile von `Preferences.swift` | Speicherung später über CloudKit |
| Bilder auslesen | `PageImages.swift` | Zwischenablage und Bilddarstellung je Plattform |
| Sepia | `PageTone.swift` | Fläche über den Seiten geht auch mit UIKit |
| Zuordnung Titel → Datei | `OtherDocuments.swift` | Lesezeichen für Dateien funktionieren auf dem iPad anders (kein `app-scope`) |
| Trinkgelder | `TipJar.swift` | StoreKit 2 ist gleich, nur die Oberfläche nicht |

Neu auf dem iPad, weil an AppKit gebunden: Fenster und Tabs, Menüs, Symbolleiste, geteilte Ansicht, Druckdialog, Werkzeuge mit Mausbedienung.

Entfällt auf dem iPad: Frage nach der Standard-App; die eigene Textauswahl unter Bildern (die Auswahl per Finger bringt PDFKit selbst mit).

## Dokumente in iCloud

Zwei Wege, die sich ergänzen:

### A: Leser-Ordner in iCloud Drive

Leser bekommt einen eigenen iCloud-Container (`iCloud.com.stefanradermacher.leser`), in der Dateien-App und im Finder als Ordner „Leser“ sichtbar. Was dort liegt, sieht jedes Gerät mit derselben Apple-ID von selbst (`NSMetadataQuery`).

- Keine Einrichtung pro Gerät.
- Neue Dateien erscheinen überall automatisch.
- Haken: Die Dateien müssen in diesen Ordner.

### B: Verknüpfte Ordner

Ein beliebiger Ordner, etwa der Readdle-Ordner mit den Paizo-PDFs, wird einmal in der Dateien-Auswahl gewählt und dort gelesen, wo er liegt (Security-Scoped Bookmark).

- Nichts muss kopiert oder verschoben werden.
- Haken: Die Freigabe gilt nur für das Gerät, auf dem sie erteilt wurde; das gibt die Sandbox vor. Jedes iPad wählt den Ordner einmal selbst. Leser kann dabei helfen: „Auf dem anderen iPad ist ‚Pathfinder‘ verknüpft. Jetzt auch hier?“

### Bei beiden

iCloud lädt Dateien erst bei Bedarf herunter. Leser zeigt die ganze Bibliothek mit Titeln, lädt ein Dokument beim Öffnen und kann Ordner auf Wunsch „offline verfügbar“ halten.

## Volltextsuche

### Der Index liegt auf jedem Gerät

- Text pro Seite mit PDFKit herausholen und in einem **SQLite-FTS5-Index** ablegen. SQLite gehört zum System, es bleibt bei „keine Fremdkomponenten“.
- FTS5 sucht schnell über die ganze Sammlung, auch nach Wortanfängen und ohne Rücksicht auf Akzente und Umlaute (Tokenizer `unicode61` mit `remove_diacritics`), und liefert Textausschnitte mit Seitenzahl.
- Der Index wird **nicht** über iCloud abgeglichen: Eine SQLite-Datenbank, in die zwei Geräte gleichzeitig schreiben, kann Schaden nehmen, und mehrere GB würden dauernd hin- und hergeschoben. Jedes Gerät baut seinen Index selbst, im Hintergrund, Dokument für Dokument.
- Dafür muss jedes Dokument einmal heruntergeladen werden. Danach kann Leser es wieder freigeben (`evictUbiquitousItem`): Der Index bleibt, der Platz wird frei.
- Speicherbedarf grob: wenige MB pro dickem Regelbuch, für tausend Bücher ein bis wenige GB.
- Eingescannte PDFs ohne Text bleiben ohne Treffer. Später denkbar: Texterkennung mit Apples Vision, langsam, aber ohne Fremdcode.

### Ausnahmen

Ordner oder einzelne Dateien lassen sich auf „nicht durchsuchen“ setzen. Sie bleiben in der Bibliothek, kommen aber nicht in den Index; etwa Kartenpakete, Bildbände oder Vorabversionen.

### Suchbereiche statt mehrerer Indizes

Ein Index mit mehreren **Suchbereichen**: gespeicherte Auswahlen aus Ordnern, Sammlungen oder Dateien, auf die sich die Suche einschränken lässt.

- Für den Nutzer wie getrennte Indizes.
- Jedes Dokument wird nur einmal erfasst, auch wenn es in mehreren Bereichen liegt.
- Ein neuer Bereich ist sofort fertig, ohne neu zu indexieren.
- Verweise auf andere Dokumente suchen ihr Buch zuerst im passenden Bereich.

## Was über iCloud abgeglichen wird

Über CloudKit im eigenen iCloud-Konto des Nutzers:

- welche Ordner zur Bibliothek gehören (für Weg B als Hinweis, nicht als Freigabe)
- Ausnahmen und Suchbereiche
- Sammlungen
- Lesestände und Lesezeichen

Nicht abgeglichen: der Index und Freigaben für verknüpfte Ordner.

## Datenschutz

Dokumente und abgeglichene Angaben liegen im iCloud-Konto des Nutzers; an den Entwickler geht weiterhin nichts. Die Datenschutzseite und die Angaben in App Store Connect sagen das ausdrücklich. Neue Berechtigungen: iCloud (Dokumente und CloudKit).

## Mac

Der Leser-Ordner in iCloud Drive ist auch auf dem Mac da. Bekommt die Mac-App später eine Bibliothek, nutzt sie dieselben Ordner, Ausnahmen und Suchbereiche; den Index baut auch der Mac selbst. Bis dahin hat der Mac keine Bibliothek; das ist eine bewusste Ungleichheit für die erste Zeit.

## Reihenfolge

Jeder Schritt ist für sich nutzbar.

1. **LeserKit herauslösen.** Die Mac-App funktioniert unverändert weiter; die bestehenden Tests sichern das ab.
2. **iPad-Leser ohne Bibliothek:** PDFs aus der Dateien-App öffnen, Gliederung, Miniaturen, Suche, Lesezeichen, Lesestellen, Seitenangaben und Verweise, Linkvorschau per langem Drücken. Könnte als 1.2 erscheinen.
3. **Bibliothek mit dem Leser-Ordner in iCloud Drive** (Weg A): Titel, Cover, Sammlungen, Lesestand, Laden bei Bedarf, „offline verfügbar“.
4. **Volltextindex** auf dem Gerät, mit Ausnahmen und Suchbereichen; Verweise finden ihr Buch über die Bibliothek.
5. **Verknüpfte Ordner** (Weg B) und **Abgleich über CloudKit** für Einstellungen, Lesestand und Lesezeichen.

Weg A zuerst, weil er ohne Einrichtung pro Gerät auskommt. Weg B danach, damit bestehende Ordner nicht umziehen müssen.

## Risiken und offene Fragen

- **Aufwand:** etwa so viel wie Leser 1.0 bis 1.1 zusammen; Bibliothek und iCloud sind der größte Teil.
- **Tests mit zwei Geräten** für Abgleich und noch nicht heruntergeladene Dateien; der Simulator reicht dafür nicht allein.
- **Speicher auf dem iPad** bei großen PDFs und beim Indexieren im Hintergrund (Hintergrundaufgaben haben Zeitgrenzen).
- **Markt:** PDF Expert, GoodReader und Documents von Readdle sind stark. Leser hebt sich über Datenschutz, Kostenlosigkeit und die Verweise zwischen Dokumenten ab, nicht über den Funktionsumfang.
- **Erfahrungen aus Kiosk** (Mac und iPad, SwiftData-Bibliothek, Hintergrundarbeit) nutzen; Kiosk selbst bleibt ohne PDF.
- Offen: Soll die Mac-App die Bibliothek gleich mitbekommen oder erst später?
