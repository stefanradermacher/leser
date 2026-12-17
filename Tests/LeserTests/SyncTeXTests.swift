// Copyright 2026 Stefan Radermacher
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import AppKit
import PDFKit
import Testing
@testable import Leser

/// From a place in a PDF to the line of its LaTeX source: reading SyncTeX files, finding the
/// source files, and the addresses that open them.
@MainActor
@Suite(.serialized)
struct SyncTeXTests {
    /// A page 800 points high with two lines of text and a page number, as TeX writes them: a box
    /// around everything, a first word with the line its paragraph ends at, and a strut from
    /// another file. 65781.76 units to a point.
    private let text = """
        SyncTeX Version:1
        Input:1:/alt/buch/./haupt.tex
        Output:pdf
        Magnification:1000
        Unit:1
        X Offset:0
        Y Offset:0
        Content:
        !10
        {1
        Input:2:/alt/buch/./kapitel/größen.tex
        [1,9:0,52625407:39469056,52625407,0
        (1,9:0,52625407:39469056,52625407,0
        [1,9:0,52625407:39469056,52625407,0
        (2,12:6578175,13156351:26312703,657817,131563
        x2,12:9209446,13156351
        g2,7:9341009,13156351
        x2,7:13156351,=
        g2,8:13287915,=
        x2,8:17103257,=
        g2,12:17103257,=
        )
        (2,15:6578175,19734528:26312703,657817,131563
        r1,9:6578175,19734528:0,657817,0
        x2,15:10525081,19734528
        )
        (1,9:19076710,51309772:1315635,657817,0
        x1,9:20063436,51309772
        )
        ]
        )
        ]
        !500
        }1
        Postamble:
        Count:20

        """

    /// The same text as a gzip file with a file name in its header.
    private let compressed = "H4sICAAAAAAC/2hhdXB0LnN5bmN0ZXgAjZJNTsMwEIX3PkXZgWQ1M3bGji2xYsUCFYkfFSEWaXHaiOJGrSMVIc7CLbhAL4aTkrQIIXURyTPzzbxnZ27e/PTWjQf3brUul94iu/RVHSzaJF+EZFJP58kwmed1FYbBbdioDk25ei7YVT7zZVFO89A2AgC782VsZePBqCjWLlhgD/vjxdIH54NlJwjsvRMSv4Re8qoMbpHMVtuv7afzreYjcmOBk1CCUtBWmlQZINVnOLDTI5ij5giOwirSGWriKJGUJLRCSRQaJN9Vfgps09JGgElT1dNsJri2RqbxTcw+u2myXcTPGyqLsci0QYrxpo01ghSkd/U4/CBx1rqjvTujZUoi+8/dqrnvHxg6Clr7FP8cCYIMe6QRalrRgFZRnhNKMFqLzv3BhIYTAEqmUvVcHPDUficUl+ID2fVyHfLXycLZuAV13AEB7Bt3KBz9egIAAA=="

    private func line(_ x: CGFloat, _ y: CGFloat, in contents: SyncTeX) -> Int? {
        contents.source(onPage: 1, at: CGPoint(x: x, y: y))?.line
    }

    // MARK: Reading

    @Test func findsTheLineOfEachWord() throws {
        let contents = try #require(SyncTeX(contents: Data(text.utf8)))
        #expect(contents.source(onPage: 1, at: CGPoint(x: 170, y: 196))
                == SyncTeX.Source(path: "/alt/buch/./kapitel/größen.tex", line: 7))
        #expect(line(230, 196, in: contents) == 8)
        // The first word carries the line of the paragraph's end in the file.
        #expect(line(120, 196, in: contents) == 7)
    }

    @Test func strutsFromOtherFilesDoNotCount() throws {
        let contents = try #require(SyncTeX(contents: Data(text.utf8)))
        #expect(contents.source(onPage: 1, at: CGPoint(x: 100, y: 296))?.path.hasSuffix("größen.tex") == true)
        #expect(line(100, 296, in: contents) == 15)
    }

    @Test func besideTheTextTheClosestLineCounts() throws {
        let contents = try #require(SyncTeX(contents: Data(text.utf8)))
        #expect(line(130, 215, in: contents) == 7)
        #expect(line(130, 285, in: contents) == 15)
        #expect(contents.source(onPage: 1, at: CGPoint(x: 300, y: 778))?.path.hasSuffix("haupt.tex") == true)
    }

    @Test func pagesWithoutText() throws {
        let contents = try #require(SyncTeX(contents: Data(text.utf8)))
        #expect(contents.source(onPage: 2, at: .zero) == nil)
    }

    @Test func compressedFiles() throws {
        let data = try #require(Data(base64Encoded: compressed))
        #expect(SyncTeX.inflated(data) == Data(text.utf8))
        let contents = try #require(SyncTeX(contents: data))
        #expect(line(230, 196, in: contents) == 8)
    }

    @Test func damagedFilesAreRefused() throws {
        let data = try #require(Data(base64Encoded: compressed))
        #expect(SyncTeX(contents: data.prefix(data.count / 2)) == nil)
        #expect(SyncTeX(contents: Data([0x1f, 0x8b])) == nil)
        #expect(SyncTeX(contents: Data("Irgendein Text".utf8)) == nil)
        #expect(SyncTeX(contents: Data()) == nil)
        // Boxes cut off in the middle, as while TeX is writing.
        #expect(SyncTeX(contents: Data((text.components(separatedBy: "x2,7").first! + "x2,\n)\n)\n)\n)\n}1\n").utf8)) != nil)
    }

    // MARK: Clicking in the document

    /// A window with a document, and a mouse event at a place on its first page, in points from
    /// the top left corner of the sheet.
    private func view(rotation: Int = 0, crop: CGRect? = nil)
        -> (window: NSWindow, view: ReaderPDFView, event: (CGPoint, NSEvent.EventType, NSEvent.ModifierFlags) -> NSEvent) {
        let document = TestPDF(texts: ["Eins", "Zwei"]).document()
        let page = document.page(at: 0)!
        page.rotation = rotation
        if let crop { page.setBounds(crop, for: .cropBox) }
        let view = ReaderPDFView(frame: NSRect(x: 0, y: 0, width: 700, height: 900))
        let window = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.displayMode = .singlePage
        view.document = document
        view.autoScales = true
        view.layoutDocumentView()
        return (window, view, { place, type, modifiers in
            let sheet = page.bounds(for: .mediaBox)
            let point = view.convert(CGPoint(x: sheet.minX + place.x, y: sheet.maxY - place.y), from: page)
            return NSEvent.mouseEvent(with: type, location: view.convert(point, to: nil), modifierFlags: modifiers,
                                      timestamp: 0, windowNumber: window.windowNumber, context: nil,
                                      eventNumber: 0, clickCount: 1, pressure: 1)!
        })
    }

    @Test(arguments: [(0, nil), (90, nil), (0, CGRect(x: 50, y: 60, width: 400, height: 600))] as [(Int, CGRect?)])
    func shiftCommandClickGivesThePlace(rotation: Int, crop: CGRect?) throws {
        let (window, view, event) = view(rotation: rotation, crop: crop)
        defer { window.close() }
        var shown: (page: Int, place: CGPoint)?
        view.canShowSource = { true }
        view.onShowSource = { shown = ($0, $1) }
        for tool in ReaderTool.allCases {
            shown = nil
            view.tool = tool
            view.mouseDown(with: event(CGPoint(x: 150, y: 250), .leftMouseDown, [.command, .shift]))
            let result = try #require(shown)
            #expect(result.page == 0)
            #expect(abs(result.place.x - 150) < 0.5 && abs(result.place.y - 250) < 0.5)
        }
    }

    @Test func contextMenuOffersTheSourceOnlyIfThereIsOne() throws {
        let (window, view, event) = view()
        defer { window.close() }
        var shown: CGPoint?
        view.onAddBookmark = { _, _ in }
        view.onShowSource = { shown = $1 }
        let click = event(CGPoint(x: 150, y: 250), .rightMouseDown, [])
        let title = String(localized: "Quelltext anzeigen", bundle: .main)
        #expect(view.menu(for: click)?.items.contains { $0.title == title } == false)
        view.canShowSource = { false }
        #expect(view.menu(for: click)?.items.contains { $0.title == title } == false)
        view.canShowSource = { true }
        let menu = try #require(view.menu(for: click))
        menu.performActionForItem(at: menu.indexOfItem(withTitle: title))
        let place = try #require(shown)
        #expect(abs(place.x - 150) < 0.5 && abs(place.y - 250) < 0.5)
    }

    // MARK: Finding files

    private func project() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("SyncTeX-\(UUID().uuidString)")
        for file in ["haupt.tex", "kapitel/größen.tex", "build/haupt.synctex.gz"] {
            let url = folder.appendingPathComponent(file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data().write(to: url)
        }
        return folder
    }

    @Test func syncTeXFileNextToThePDF() throws {
        let folder = try project()
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(SyncTeX.file(for: folder.appendingPathComponent("build/haupt.pdf"))?.lastPathComponent == "haupt.synctex.gz")
        #expect(SyncTeX.file(for: folder.appendingPathComponent("haupt.pdf")) == nil)
        #expect(!SourceJump.isAvailable(for: nil))
    }

    @Test func movedProjectsAreFoundNextToThePDF() throws {
        let folder = try project()
        defer { try? FileManager.default.removeItem(at: folder) }
        let expected = folder.appendingPathComponent("kapitel/größen.tex").standardizedFileURL.path
        let main = "/alt/buch/./haupt.tex"
        for place in ["haupt.synctex.gz", "build/haupt.synctex.gz"] {
            let file = folder.appendingPathComponent(place)
            #expect(SourceJump.locate("/alt/buch/./kapitel/größen.tex", main: main, beside: file) == expected)
            #expect(SourceJump.locate("./kapitel/größen.tex", main: "haupt.tex", beside: file) == expected)
            #expect(SourceJump.locate(folder.path + "/./kapitel/größen.tex", main: main, beside: file) == expected)
            // A package of the TeX installation, and a file that is gone.
            #expect(SourceJump.locate("/anderswo/article.cls", main: main, beside: file) == nil)
            #expect(SourceJump.locate("/alt/buch/fehlt.tex", main: main, beside: file) == nil)
        }
    }

    @Test func aFolderCoversEverythingInIt() {
        let file = URL(fileURLWithPath: "/Nutzer/Texte/Arbeit/haupt.synctex.gz")
        #expect(SourceJump.contains("/Nutzer/Texte", file))
        #expect(SourceJump.contains("/Nutzer/Texte/Arbeit", file))
        #expect(!SourceJump.contains("/Nutzer/Texte/Arb", file))
        #expect(!SourceJump.contains("/Nutzer/Bilder", file))
    }

    // MARK: Editors

    @Test func addressesOfEditors() {
        let path = "/Über Bäume/a&b #1.tex"
        let encoded = "/%C3%9Cber%20B%C3%A4ume/a%26b%20%231.tex"
        #expect(SourceEditor.visualStudioCode.url(path: path, line: 7)?.absoluteString == "vscode://file\(encoded):7")
        #expect(SourceEditor.bleistift.url(path: path, line: 7)?.absoluteString == "bleistift://open?file=\(encoded)&line=7")
        #expect(SourceEditor.intelliJ.url(path: path, line: 7)?.absoluteString == "idea://open?file=\(encoded)&line=7")
        #expect(SourceEditor.pyCharm.url(path: path, line: 7)?.absoluteString == "pycharm://open?file=\(encoded)&line=7")
        #expect(SourceEditor.phpStorm.url(path: path, line: 7)?.absoluteString == "phpstorm://open?file=\(encoded)&line=7")
        #expect(SourceEditor.textMate.url(path: path, line: 7)?.absoluteString == "txmt://open?url=file://\(encoded)&line=7")
        // The same file name, spelled with separate accents.
        #expect(SourceEditor.visualStudioCode.url(path: path.decomposedStringWithCanonicalMapping, line: 7)
                == SourceEditor.visualStudioCode.url(path: path, line: 7))
    }

    @Test func addressesOfTheUsersOwn() {
        func address(_ template: String) -> String? {
            SourceEditor.url(from: template, path: "/a.tex", line: 3)?.absoluteString
        }
        #expect(address(" mein://open?f={datei}&l={zeile} ") == "mein://open?f=/a.tex&l=3")
        #expect(address("mein://open?f={file}&l={line}") == "mein://open?f=/a.tex&l=3")
        #expect(address("mein://open?f={datei}") == "mein://open?f=/a.tex")
        #expect(address("") == nil)
        #expect(address("mein://open") == nil)
        #expect(address("{datei}") == nil)
        // Never into the web: the path of the file is nobody's business.
        #expect(address("https://example.com/?f={datei}") == nil)
    }

    // MARK: From the editor to the PDF

    @Test func placesFromAnEditor() throws {
        let url = try #require(URL(string: "leser://show?file=%2f%c3%9cber%20B%26b.pdf&page=5&x=100&y=500.5&width=200&height=10.5"))
        let place = try #require(SourcePlace(url))
        #expect(place.path == "/Über B&b.pdf")
        #expect(place.page == 4)
        #expect(place.rect == CGRect(x: 100, y: 490, width: 200, height: 10.5))
        let page = PDFPage()
        page.setBounds(CGRect(x: 10, y: 20, width: 600, height: 800), for: .mediaBox)
        #expect(place.rect(on: page) == CGRect(x: 110, y: 319.5, width: 200, height: 10.5))
    }

    @Test func incompletePlacesAreIgnored() {
        for address in ["leser://show", "leser://open?file=/a.pdf&page=1&x=1&y=1&width=1&height=1",
                        "leser://show?file=a.pdf&page=1&x=1&y=1&width=1&height=1",
                        "leser://show?file=/a.pdf&page=0&x=1&y=1&width=1&height=1",
                        "leser://show?file=/a.pdf&page=1&x=nan&y=1&width=1&height=1",
                        "leser://show?file=/a.pdf&page=1&x=1&y=1&width=-1&height=1",
                        "https://show?file=/a.pdf&page=1&x=1&y=1&width=1&height=1"] {
            #expect(URL(string: address).flatMap(SourcePlace.init) == nil, "\(address)")
        }
    }

    @Test @MainActor func aPlaceWaitsForItsDocument() throws {
        let place = try #require(URL(string: "leser://show?file=/tmp/B%c3%a4ume.pdf&page=2&x=1&y=9&width=1&height=1")
            .flatMap(SourcePlace.init))
        SourcePlaces.show(place)
        // The same file, spelled with separate accents.
        let url = URL(fileURLWithPath: "/tmp/Bäume.pdf".decomposedStringWithCanonicalMapping)
        #expect(SourcePlaces.recent(for: url) == place)
        #expect(SourcePlaces.recent(for: URL(fileURLWithPath: "/tmp/anderes.pdf")) == nil)
        #expect(SourcePlaces.recent(for: url, now: .now + 60) == nil)
    }

    @Test func scriptsForEditors() {
        let call = "#!/bin/bash\n\"\(EditorSetup.script)\" "
        #expect(EditorSetup.text(for: .bbEdit) == call + "\"$BB_DOC_SELSTART_LINE\" \"$BB_DOC_PATH\"\n")
        for editor in [SourceEditor.intelliJ, .pyCharm, .phpStorm] {
            #expect(EditorSetup.text(for: editor) == "$LineNumber$ \"$FilePath$\"")
        }
        // Without the last line, TextMate would delete selected text.
        #expect(EditorSetup.text(for: .textMate)
                == call + "\"${TM_SELECTION%%[^0-9]*}\" \"$TM_FILEPATH\"\nexit 200\n")
    }

    @Test func theScriptForEditorsIsInTheApp() {
        #expect(FileManager.default.isExecutableFile(atPath: EditorSetup.script))
    }
}
