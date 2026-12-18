<p align="center">
  <img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" alt="App-Symbol von Leser" width="128">
</p>

<h1 align="center">Leser</h1>

<p align="center">Ein kostenloser, quelloffener PDF-Betrachter für macOS, gemacht zum Lesen.</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6815862046"><strong>Im Mac App Store laden</strong></a>
</p>

<p align="center">
  <a href="https://stefanradermacher.com/projects/leser">Website</a> ·
  <a href="docs/Leser-Handbuch.pdf">Handbuch</a> ·
  <a href="README.md">English</a>
</p>

![Leser zeigt zwei Kapitel eines Handbuchs in geteilter Ansicht, mit Lesezeichen und Gliederung in der Seitenleiste](docs/screenshots/4-geteilt.png)

## Worum es geht

Leser ist zum Lesen und Navigieren in längeren Dokumenten gemacht: Handbücher, Fachtexte, technische Dokumentationen und Nachschlagewerke. Behalte zwei Seiten oder Dokumente gleichzeitig im Blick, folge Verweisen, ohne deine Lesestelle zu verlieren, und lies dort weiter, wo du aufgehört hast.

Leser ist ein Betrachter, kein Editor, und verändert deine Dokumente nie.

## Funktionen

- **Geteilte Ansicht:** nebeneinander oder untereinander, jede Hälfte mit eigener Position, eigenem Zoom und eigener Anzeige. Die zweite Hälfte kann ein anderes Dokument zeigen.
- **Linkvorschau:** Ruht der Mauszeiger auf einem Link, siehst du das Ziel, ohne die Seite zu verlassen, und kannst die Vorschau anheften. Auch Seitenangaben wie „siehe Seite 12“ werden zu Links.
- **Gedruckte Seitenzahlen:** Hat ein PDF einen Umschlag oder ein Vorwort vor Seite 1, richtet sich Leser nach den Zahlen auf den Seiten, auch nach römischen.
- **Verweise auf andere Dokumente:** Ein Seitenverweis führt in ein anderes PDF. Leser fragt einmal, welche Datei zu dem Titel gehört.
- **Gliederung, Miniaturen und Lesezeichen:** Lesezeichen bleiben beim Dokument, auch wenn du die Datei umbenennst, verschiebst oder mit LaTeX neu erzeugst.
- **Volltextsuche:** alle Fundstellen in einer Seitenleiste, mit Textausschnitt und Seitenzahl.
- **Automatisches Neuladen und SyncTeX:** zeigt die neue Fassung, wenn ein anderes Programm die Datei ändert, etwa beim Setzen eines LaTeX-Dokuments, und springt zwischen PDF und LaTeX-Quelltext hin und her.
- **Sauber kopieren:** Text kommt in Absätzen an, mit Fett und Kursiv; Bilder lassen sich in voller Auflösung kopieren oder sichern.
- **Angenehm lesen:** merkt sich die Lesestelle, auf Wunsch mit Sepia-Ton.

![Vorschau einer Seitenangabe über dem Text](docs/screenshots/3-vorschau.png)

![Suchtreffer in der Seitenleiste, alle Fundstellen im Dokument hervorgehoben](docs/screenshots/2-suche.png)

## Voraussetzungen

- macOS 15 oder neuer
- Deutsch und Englisch

Leser ist kostenlos, mit allen Funktionen. Keine Werbung, keine Abonnements. Die optionalen In-App-Käufe sind freiwillige Trinkgelder und schalten nichts frei.

## Datenschutz

Kein Tracking, keine Analyse, keine Datensammlung. Leser baut selbst keine Verbindung ins Internet auf; nur das freiwillige Trinkgeld läuft über den App Store. Deine Dokumente und Einstellungen bleiben auf deinem Mac. Siehe [Datenschutzerklärung](https://stefanradermacher.com/projects/leser/datenschutz).

## Dokumentation und Hilfe

- [Handbuch](docs/Leser-Handbuch.pdf), auch in der App unter „Hilfe“
- [Versionshinweise](CHANGELOG.md)
- [Hilfe](https://stefanradermacher.com/projects/leser/support)
- [Fehler melden oder Funktion vorschlagen](https://github.com/stefanradermacher/leser/issues) (bitte keine vertraulichen Dokumente anhängen)

## Selbst bauen

Nötig ist Xcode 27 oder neuer. `Leser.xcodeproj` öffnen und ⌘R drücken, oder ohne Xcode-Oberfläche und ohne Installation:

```sh
./build.sh --no-install
```

Die App liegt dann unter `build/Leser.app`. Ohne `--no-install` installiert das Skript sie außerdem nach `/Applications`. Ein Entwicklerkonto ist nicht nötig. Alles Weitere steht in der [Entwicklerdokumentation](docs/development.md).

Die offizielle fertige App gibt es nur im Mac App Store.

## Lizenz und Kennzeichen

Der Quellcode steht unter der [Apache-Lizenz 2.0](LICENSE). Der Name „Leser“, das App- und das Dokumentsymbol, die Monogramme und das Skript, das die Symbole zeichnet, sind nicht Teil des lizenzierten Werks; siehe [TRADEMARKS.md](TRADEMARKS.md) und [NOTICE](NOTICE).

---

**[SR Projects](https://stefanradermacher.com/projects/)** · Kleine, schnelle Werkzeuge. Ohne Tracking. Ohne Werbung. Ohne Schnickschnack.

Ebenfalls von SR Projects: [Motiv](https://github.com/stefanradermacher/motiv), ein Bildbetrachter für macOS.
