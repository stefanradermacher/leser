<p align="center">
  <img src="Resources/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" alt="Leser app icon" width="128">
</p>

<h1 align="center">Leser</h1>

<p align="center">A free, open-source PDF reader for Mac, built for reading.</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6815862046"><strong>Download on the Mac App Store</strong></a>
</p>

<p align="center">
  <a href="https://stefanradermacher.com/projects/leser">Website</a> ·
  <a href="docs/Leser-Manual.pdf">User Manual</a> ·
  <a href="README.de.md">Deutsch</a>
</p>

![Leser showing two chapters of a manual side by side in split view, with bookmarks and outline in the sidebar](docs/screenshots/en/4-split.png)

## Overview

Leser is designed for reading and navigating longer documents: manuals, academic papers, technical documentation, and reference books. Keep two pages or documents in view, follow references without losing your place, and return to where you left off.

It is a viewer, not an editor, and never modifies your documents.

> “Leser” [ˈleːzɐ] is the German word for “reader”.

## Features

- **Split view:** side by side or stacked, each half with its own position, zoom, and page layout. The second half can show a different document.
- **Link previews:** rest the pointer on a link to see where it leads without leaving the page, and pin the preview to keep it open. Page references such as “see page 12” become links too.
- **Printed page numbers:** when a PDF has a cover or a preface before page 1, Leser goes by the numbers printed on the pages, Roman ones included.
- **References across documents:** follow a page reference into another PDF. Leser asks once which file belongs to the title.
- **Outline, thumbnails, and bookmarks:** bookmarks stay with the document, even if you rename or move the file, or make it anew with LaTeX.
- **Full-text search:** every match in a sidebar, with a snippet and the page number.
- **Automatic reload and SyncTeX:** shows the new version when another program changes the file, for example when a LaTeX document is typeset, and jumps between PDF and LaTeX source in both directions.
- **Clean copying:** text arrives in paragraphs with bold and italic; pictures can be copied or saved in full resolution.
- **Comfortable reading:** resumes where you stopped, with an optional sepia tone.

![A page reference shown as a preview above the text](docs/screenshots/en/3-preview.png)

![Search results listed in a sidebar, with all matches highlighted in the document](docs/screenshots/en/2-search.png)

## Requirements

- macOS 15 or later
- English and German

Leser is free, with all features included. There are no ads and no subscriptions. The optional in-app purchases are voluntary tips that unlock nothing.

## Privacy

No tracking, no analytics, no data collection. Leser itself never connects to the internet; only a voluntary tip goes through the App Store. Your documents and settings stay on your Mac. See the [privacy policy](https://stefanradermacher.com/projects/leser/datenschutz).

## Documentation and Support

- [User Manual](docs/Leser-Manual.pdf), also available in the app under Help
- [Changelog](CHANGELOG.en.md)
- [Support](https://stefanradermacher.com/projects/leser/support)
- [Report a bug or suggest a feature](https://github.com/stefanradermacher/leser/issues) (please do not attach confidential documents)

## Building from Source

You need Xcode 27 or later. Open `Leser.xcodeproj` and press ⌘R, or build from the command line without installing:

```sh
./build.sh --no-install
```

The app is written to `build/Leser.app`. Without `--no-install`, the script also installs it in `/Applications`. No developer account is needed. Details are in the [development documentation](docs/development.md) (in German).

The official prebuilt app is distributed only through the Mac App Store.

## License and Trademarks

The source code is licensed under the [Apache License 2.0](LICENSE). The name “Leser”, the app and document icons, the monograms, and the script that draws the icons are not part of the licensed work; see [TRADEMARKS.md](TRADEMARKS.md) and [NOTICE](NOTICE).

---

**[SR Projects](https://stefanradermacher.com/projects/)** · Small, fast tools. No tracking. No ads. No nonsense.

Also from SR Projects: [Motiv](https://github.com/stefanradermacher/motiv), an image viewer for Mac.
