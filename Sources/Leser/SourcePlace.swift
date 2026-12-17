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
import SwiftUI

/// A place in a PDF an editor asks to show: where a line of the LaTeX source ended up.
///
/// The script `displayline` in the app finds the place with the `synctex` of the TeX
/// installation, outside of the sandbox. It opens the PDF and then an address such as
/// `leser://show?file=/buch.pdf&page=5&x=117&y=572&width=202&height=14`. Such an address never
/// opens a file: it only moves a document that is open or just being opened.
struct SourcePlace: Equatable {
    static let scheme = "leser"

    let path: String
    /// From 0.
    let page: Int
    /// In points from the top left corner of the sheet.
    let rect: CGRect

    init?(_ url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, url.host()?.lowercased() == "show",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        else { return nil }
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        func number(_ name: String) -> CGFloat? {
            // No sheet of paper is larger.
            value(name).flatMap(Double.init).flatMap { abs($0) < 100_000 ? CGFloat($0) : nil }
        }
        guard let path = value("file"), path.hasPrefix("/"),
              let page = value("page").flatMap(Int.init), page > 0,
              let x = number("x"), let y = number("y"), let width = number("width"), let height = number("height"),
              width >= 0, height >= 0
        else { return nil }
        self.path = path
        self.page = page - 1
        // TeX gives the lower edge.
        rect = CGRect(x: x, y: y - height, width: width, height: height)
    }

    /// The place in the coordinates of its page.
    func rect(on page: PDFPage) -> CGRect {
        let sheet = page.bounds(for: .mediaBox)
        return CGRect(x: sheet.minX + rect.minX, y: sheet.maxY - rect.maxY, width: rect.width, height: rect.height)
    }
}

/// Receives the places editors ask for.
@MainActor
enum SourcePlaces {
    /// The places asked for a moment ago, by file. A document takes its place when it opens, and
    /// again when it is reloaded: an editor may ask before Leser has noticed the new version.
    private static var recent: [String: (place: SourcePlace, date: Date)] = [:]
    private static let lifetime: TimeInterval = 10
    private static var receiver: Receiver?

    static func install() {
        let receiver = Receiver()
        self.receiver = receiver
        // SwiftUI would open a window for an address. AppKit sets its own receiver while the app
        // launches, so this one is set before that and once more afterwards.
        for name in [NSApplication.willFinishLaunchingNotification, NSApplication.didFinishLaunchingNotification] {
            NotificationCenter.default.addObserver(receiver, selector: #selector(Receiver.register), name: name, object: nil)
        }
    }

    static func show(_ place: SourcePlace) {
        recent[key(place.path)] = (place, .now)
        ReaderState.open(for: URL(fileURLWithPath: place.path))?.primary.show(place)
    }

    static func recent(for url: URL?, now: Date = .now) -> SourcePlace? {
        recent = recent.filter { now.timeIntervalSince($0.value.date) < lifetime }
        return url.flatMap { recent[key($0.path)]?.place }
    }

    /// The same for every way to write the path of a file.
    static func key(_ path: String) -> String {
        URL(fileURLWithPath: path).resolvingSymlinksInPath().path.precomposedStringWithCanonicalMapping.lowercased()
    }

    private final class Receiver: NSObject {
        @MainActor @objc func register() {
            NSAppleEventManager.shared().setEventHandler(
                self, andSelector: #selector(receive(_:reply:)),
                forEventClass: AEEventClass(kInternetEventClass), andEventID: AEEventID(kAEGetURL))
        }

        @MainActor @objc func receive(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
            guard let address = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
                  let place = URL(string: address).flatMap(SourcePlace.init)
            else { return }
            SourcePlaces.show(place)
        }
    }
}

// MARK: - Highlight

/// Marks a place on a page for a moment, laid over the pages so it scrolls and zooms with them.
final class PlaceHighlight: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // Above the views PDFKit adds for pages as they come into view.
        layer?.zPosition = 1000
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Clicks go through to the pages.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        // Pages are light in dark mode too, so one color fits both.
        NSColor.systemYellow.withAlphaComponent(0.4).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 3, yRadius: 3).fill()
    }
}

// MARK: - Settings

/// What to enter in an editor so that it shows its line in Leser, ready to copy.
struct EditorSetup: View {
    let editor: SourceEditor

    static var script: String {
        Bundle.main.url(forResource: "displayline", withExtension: nil)?.path ?? ""
    }

    /// What to copy for an editor: the arguments for the script, a script of its own that calls
    /// it, or for Visual Studio Code the settings of LaTeX Workshop.
    static func text(for editor: SourceEditor) -> String {
        switch editor {
        case .visualStudioCode:
            """
            "latex-workshop.view.pdf.viewer": "external",
            "latex-workshop.view.pdf.external.viewer.command": "open",
            "latex-workshop.view.pdf.external.viewer.args": ["-a", "\(Bundle.main.bundlePath)", "%PDF%"],
            "latex-workshop.view.pdf.external.synctex.command": "\(script)",
            "latex-workshop.view.pdf.external.synctex.args": ["%LINE%", "%PDF%", "%TEX%"],
            """
        case .bleistift: ""
        case .intelliJ, .pyCharm, .phpStorm: #"$LineNumber$ "$FilePath$""#
        case .textMate:
            // TM_LINE_NUMBER is missing while text is selected; TM_SELECTION starts with the line
            // in any case. A new command replaces the selection with its output, which would
            // delete it: 200 tells TextMate to leave the text alone.
            shellScript(line: "${TM_SELECTION%%[^0-9]*}", file: "$TM_FILEPATH", end: "exit 200\n")
        case .bbEdit: shellScript(line: "$BB_DOC_SELSTART_LINE", file: "$BB_DOC_PATH")
        case .custom: String(localized: "ZEILE TEX-DATEI")
        }
    }

    /// For editors that run scripts and tell them line and file in variables.
    private static func shellScript(line: String, file: String, end: String = "") -> String {
        """
        #!/bin/bash
        "\(script)" "\(line)" "\(file)"
        \(end)
        """
    }

    var body: some View {
        Section {
            switch editor {
            case .bleistift:
                LabeledContent("Befehl in Bleistift") { Text("Im PDF zeigen (⌃⌘J)") }
            case .visualStudioCode:
                CopyRow(title: "Einstellungen für LaTeX Workshop", text: Self.text(for: editor), shown: "settings.json")
            case .bbEdit, .textMate:
                CopyRow(title: "Skript für \(editor.name)", text: Self.text(for: editor), shown: "displayline")
            case .intelliJ, .pyCharm, .phpStorm, .custom:
                CopyRow(title: "Programm", text: Self.script)
                CopyRow(title: "Argumente", text: Self.text(for: editor))
            }
        } header: {
            Text("Vom Editor zum PDF")
        } footer: {
            switch editor {
            case .bleistift:
                SettingsFooter("„Bearbeiten → Im PDF zeigen“ oder ein Klick mit ⇧⌘ in den Text zeigt die Zeile in Leser. In Bleistift ist nichts einzurichten.")
            case .visualStudioCode:
                SettingsFooter("Füge die Einstellungen in die Datei „settings.json“ von Visual Studio Code ein. Die Erweiterung LaTeX Workshop zeigt die Zeile dann mit ⌥⌘J in Leser.")
            case .intelliJ, .pyCharm, .phpStorm:
                SettingsFooter("Lege in \(editor.name) unter „Tools → External Tools“ ein Werkzeug mit diesen Angaben an und gib ihm unter „Keymap“ ein Tastenkürzel.")
            case .bbEdit:
                SettingsFooter("Sichere das Skript als „In Leser zeigen.sh“ in dem Ordner, den BBEdit im Skriptmenü mit „Open Scripts Folder“ öffnet. Es steht danach in diesem Menü.")
            case .textMate:
                SettingsFooter("Wähle in TextMate unter „Bundles → Edit Bundles …“ ein Bundle aus und lege darin mit ⌘N einen Befehl („Command“) an. Füge das Skript ein und gib dem Befehl unter „Key Equivalent“ ein Tastenkürzel.")
            case .custom:
                SettingsFooter("Richte in deinem Editor einen Befehl ein, der dieses Programm mit Zeile und Quelldatei aufruft. Das PDF dazu findet Leser selbst. Anleitungen für „displayline“ aus Skim gelten genauso.")
            }
        }
    }
}

/// A text to copy, shortened in the middle if it is long.
private struct CopyRow: View {
    let title: LocalizedStringKey
    let text: String
    var shown: String?
    @State private var copied = false

    var body: some View {
        LabeledContent {
            HStack(spacing: 8) {
                Text(shown ?? text)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 330, alignment: .trailing)
                    .help(text)
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    copied = true
                } label: {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .frame(width: 16)
                }
                .buttonStyle(.borderless)
                .help("Kopieren")
                .accessibilityLabel("Kopieren")
                .task(id: copied) {
                    guard copied, (try? await Task.sleep(for: .seconds(1.5))) != nil else { return }
                    copied = false
                }
            }
        } label: {
            Text(title)
                .fixedSize()
        }
    }
}
