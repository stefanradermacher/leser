# Changes

What changed in Leser from version to version. Deutsche Fassung: [CHANGELOG.md](CHANGELOG.md).

## 1.2 – 18 December 2026

### New

**From the PDF to the LaTeX source.** A ⇧⌘-click or “Show Source” in the context menu opens that place in the source, in the right file and at the right line. The document has to be typeset with SyncTeX for this (option “-synctex=1”). Choose the editor in the settings under “LaTeX”: Bleistift, Visual Studio Code, IntelliJ IDEA, PyCharm, PhpStorm, TextMate, BBEdit, or any other that opens files by an address.

**From the editor to the PDF.** Your editor displays the line you are writing in Leser, and Leser highlights it for a moment. What to enter for this in Bleistift, Visual Studio Code, IntelliJ IDEA, PyCharm, PhpStorm, TextMate, BBEdit, or another editor is in the settings under “LaTeX”, ready to copy. Instructions for Skim apply as well.

**Printed page numbers.** Many PDFs have a cover or a preface before page 1 but do not contain page labels. Leser now reads the numbers off the pages, Roman ones included: “Go to Page”, references such as “see page 12”, the outline, bookmarks, and search results go by them. If Leser does not recognise them, enter the number of the current page in the document information.

**Pin the preview.** The preview of a link or page reference can be pinned with the pin in its corner or from the context menu. It then stays open in a small window above the document that can be moved and resized, and in which you can scroll and zoom. Handy for a figure the text keeps coming back to.

**Open references in split view.** A right-click on a link or page reference now offers “Open in Split View”. The target appears in the other half of the window, and the text you are reading stays where it is.

### Improved

**Bookmarks survive new versions.** When a PDF is made anew, by LaTeX for instance, Leser finds your bookmarks and the place you last read by their text, even if pages were added or removed. This also works if the document was not open at the time, as long as the file is in the same place.

**Default app on macOS 15.** macOS 15 does not allow apps from the App Store to make themselves the default app. Instead of a button that has no effect there, the settings now describe how to do it in the Finder. Keeping the current app when macOS asks no longer leads to an error message.

### Fixed

- When both halves of the split view showed the same document, the context menu always belonged to the second one. After a right-click in the first half, “Add Bookmark …” then kept the wrong place.
- A reference into a document that was already open sometimes did not go to the page it named.

## 1.1.2 – 26 October 2026

### Improved

**Accent colour of its own.** Leser now has an accent colour of its own, the red of its icon. If the accent colour “Multicolour” is chosen in System Settings under “Appearance”, buttons, switches, and selections in Leser take on this colour; with any other choice, the system's colour stays.

### Fixed

- In sepia, text looked blurred. The pages are now drawn in full sharpness and only tinted; the tone stays the same.
- If macOS did not let Leser become the default app for PDFs, clicking “Set as Default” did nothing. Leser now gives the reason and explains how to do it in the Finder.

## 1.1.1 – 20 October 2026

### New

**Tools.** On the right of the toolbar and in the new “Tools” menu you choose what dragging with the mouse does: Text Selection, Rectangular Selection or Scroll. With the rectangular selection you copy an area of the page as a picture. Scroll moves a page that is larger than the window by hand; this also works at any time with the space bar held down or with the middle mouse button. Leser remembers the tool for new windows.

**Saving pictures.** A right-click on a picture offers “Copy Image” and “Save Image As…”. Leser takes the picture as the document holds it: in full resolution and with its transparent background.

### Improved

**Text below pictures.** Text can now be selected where a picture lies over it, at its transparent edge for instance. A selection no longer takes pictures with it, and a double or triple click there selects a word or a line.

### Behind the scenes

- Leser may now also write files you choose in the save dialog; this is needed for “Save Image As…”. Leser still never modifies documents.
- Tests for the tools and for reading pictures.

## 1.1 – 3 October 2026

### New

**Bookmarks.** Leser keeps places you want to come back to. ⌘D sets a bookmark for the place at the top of the window, a right-click sets one exactly where you click on the page or at an entry of the outline. As the name Leser suggests the heading of the place. The bookmarks have an area of their own above the outline, where you can also rename and delete them, and are listed in the new “Bookmarks” menu. ⌃⌘3 shows and hides the area, and its height can be dragged; a double-click on the divider fits it to the contents again.

**Link preview.** When the pointer rests on a link for a moment, Leser shows in a small window where it leads, without leaving the page. A click jumps there.

**Page references become links.** References such as “see page 12” or “(page 359)” behave like links, even where the document does not contain them as links: with a preview and a jump to the page given. Leser counts the pages the way they are printed.

**References to other documents.** When a text names a page in another document, such as “(Atlas of the Stars, p. 42)”, clicking it opens that document at the page, in a new tab or in the second view. The first time, Leser asks which file belongs to the title and remembers it for all documents. Real links to other PDF files work the same way. Under “References” in the settings, all assigned documents are listed; you can show them in the Finder, assign another file or remove the assignment.

**Back and forward with the mouse.** The side buttons of a mouse, or a swipe on the trackpad or a Magic Mouse, take you back to where you were before a jump, and there again.

**Sepia.** “View → Sepia” tints the pages like warm paper, easier on the eyes for long reading. Printing and copying are not affected.

**Manual in the app.** “Help → Leser Manual” opens the manual right in Leser, in English or German and without an internet connection.

### Improved

**Copying.** Copied text arrives in paragraphs instead of line by line, and words hyphenated at the end of a line are joined again. Bold and italic are kept. White text, from coloured heading bars for instance, turns black so that it stays readable on a white background.

**Printing.** A section of its own in the print dialog offers actual size, “Shrink large pages” and “Scale to paper size”, as well as turning landscape pages. Actual size is now the default; Leser used to print every page a little smaller than other programs. Leser remembers the choice for the next print.

**Page numbers as in the book.** Between the page arrows stands the page label of the document, such as “xi” or “12”; clicking it opens “Go to Page”, which understands these labels as well. The window subtitle shows the position in the document, such as “11 of 300”.

**Search from the current page.** The search first shows the match on the page you are on or after it, and only then the ones before. This can be switched off in the settings.

**Reading position and bookmarks belong to the document.** Leser recognises a document by its identifier rather than its file name. The reading position and the bookmarks therefore stay when you rename or move the file, and a copy opens at the same place. Reading positions stored before are taken over.

**Split view when you continue reading.** If you close a document in split view, Leser opens it that way again next time, with both halves where they were.

**Settings in tabs.** The settings are divided into “General”, “View” and “References”.

**Manual.** The manual describes all new features, and its page references demonstrate them right away.

### Fixed

- Outline entries with sub-entries at the top level could no longer be clicked.
- Clicking the outline entry already highlighted did not go back to the start of the chapter.
- When Leser was started without a document and a PDF was chosen in the Open dialog, the window opened slightly offset.
- A window filling the whole screen was offset when another document was opened, and cut off as a result.

### Behind the scenes

- Unit tests for the parts with logic of their own, run with `./test.sh`.
- Test documents with links between two files in `testdata/`.
- A debug build with an identifier of its own, which can run next to the installed app.

## 1.0 – 1 October 2026

First release in the Mac App Store.
