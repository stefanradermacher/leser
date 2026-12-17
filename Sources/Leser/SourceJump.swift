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
import SwiftUI

/// Shows the source of a place in a PDF made with LaTeX: looks the place up in the SyncTeX file
/// next to the PDF and opens the file it names in the user's editor, at the right line.
///
/// The sandbox shows Leser that the SyncTeX file exists, but lets it read only the PDF. So the
/// first time, the user is asked for the folder of the project; it is remembered and covers
/// everything in it, so a folder with all projects needs to be chosen only once.
@MainActor
@Observable
final class SourceJump {
    static let shared = SourceJump()
    static let foldersKey = "sourceFolders"

    /// The folders the user has given access to: security-scoped bookmarks by path.
    private(set) var folders: [String: Data]
    /// Folders in use, kept accessible until Leser quits.
    @ObservationIgnored private var opened: [String: URL] = [:]
    /// The SyncTeX file read last, read again once it has changed.
    @ObservationIgnored private var loaded: (url: URL, date: Date, contents: SyncTeX)?

    init() {
        folders = UserDefaults.standard.dictionary(forKey: Self.foldersKey) as? [String: Data] ?? [:]
    }

    /// Whether there is a SyncTeX file for a PDF.
    static func isAvailable(for pdf: URL?) -> Bool {
        pdf.flatMap(SyncTeX.file) != nil
    }

    // MARK: Showing the source

    /// Opens the source of a place on a page (index from 0, place from its top left corner).
    func show(page: Int, place: CGPoint, of pdf: URL, in window: NSWindow?) {
        guard let file = SyncTeX.file(for: pdf) else { return }
        guard canRead(file) else {
            askForFolder(of: file, in: window) { [weak self] in
                self?.show(page: page, place: place, of: pdf, in: window)
            }
            return
        }
        guard let contents = contents(of: file) else {
            alert(String(localized: "„\(file.lastPathComponent)“ ist keine lesbare SyncTeX-Datei."),
                  String(localized: "Übersetze das Dokument noch einmal mit der Option „-synctex=1“."), in: window)
            return
        }
        guard let source = contents.source(onPage: page + 1, at: place) else {
            NSSound.beep()
            return
        }
        guard let path = Self.locate(source.path, main: contents.mainInput, beside: file) else {
            alert(String(localized: "Die Quelldatei „\((source.path as NSString).lastPathComponent)“ wurde nicht gefunden."),
                  String(localized: "Sie wurde seit dem letzten Übersetzen verschoben oder umbenannt. Übersetze das Dokument noch einmal, dann stimmen die Angaben wieder."),
                  in: window)
            return
        }
        let editor = SourceEditor.current
        guard let url = editor.url(path: path, line: source.line), let application = editor.application else {
            alert(String(localized: "Kein Editor für den Quelltext gefunden."),
                  String(localized: "Wähle in den Einstellungen unter „LaTeX“, welcher Editor den Quelltext öffnen soll."), in: window)
            return
        }
        Task {
            do {
                // Bleistift runs in the sandbox as well. Opening the file gives it access, which
                // an address cannot do; the address then names the line.
                if editor == .bleistift {
                    try await NSWorkspace.shared.open([URL(fileURLWithPath: path)], withApplicationAt: application,
                                                      configuration: NSWorkspace.OpenConfiguration())
                }
                try await NSWorkspace.shared.open([url], withApplicationAt: application,
                                                  configuration: NSWorkspace.OpenConfiguration())
            } catch {
                NSApp.presentError(error)
            }
        }
    }

    private func contents(of file: URL) -> SyncTeX? {
        let date = SyncTeX.modificationDate(of: file)
        if let loaded, loaded.url == file, loaded.date == date { return loaded.contents }
        guard let data = try? Data(contentsOf: file), let contents = SyncTeX(contents: data) else { return nil }
        loaded = (file, date, contents)
        return contents
    }

    /// Where a source file is now. TeX writes absolute paths in general, which no longer fit
    /// once the project has been moved or comes from another computer. Then its place relative
    /// to the main file counts, next to the PDF or, if that is in a folder of its own, above it.
    static func locate(_ path: String, main: String?, beside file: URL) -> String? {
        func existing(_ path: String) -> String? {
            let path = URL(fileURLWithPath: path).standardizedFileURL.path
            return FileManager.default.fileExists(atPath: path) ? path : nil
        }
        let folder = file.deletingLastPathComponent(), bases = [folder, folder.deletingLastPathComponent()]
        var relative = path
        if path.hasPrefix("/") {
            if let found = existing(path) { return found }
            guard let main, main.hasPrefix("/") else { return nil }
            let root = URL(fileURLWithPath: main).standardizedFileURL.deletingLastPathComponent().path + "/"
            let source = URL(fileURLWithPath: path).standardizedFileURL.path
            guard source.hasPrefix(root) else { return nil }
            relative = String(source.dropFirst(root.count))
        }
        return bases.lazy.compactMap { existing($0.appendingPathComponent(relative).path) }.first
    }

    // MARK: Access to the folder

    private func canRead(_ file: URL) -> Bool {
        if FileManager.default.isReadableFile(atPath: file.path) { return true }
        for path in folders.keys where Self.contains(path, file) && opened[path] == nil {
            open(path)
        }
        return FileManager.default.isReadableFile(atPath: file.path)
    }

    private func open(_ path: String) {
        var stale = false
        guard let data = folders[path],
              let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, relativeTo: nil,
                                 bookmarkDataIsStale: &stale),
              url.startAccessingSecurityScopedResource()
        else { return }
        opened[path] = url
        // Renew a bookmark that has become outdated while it still works.
        if stale { remember(url, as: path) }
    }

    static func contains(_ folder: String, _ file: URL) -> Bool {
        let folder = URL(fileURLWithPath: folder).resolvingSymlinksInPath().pathComponents
        return file.resolvingSymlinksInPath().pathComponents.starts(with: folder)
    }

    private func askForFolder(of file: URL, in window: NSWindow?, then proceed: @escaping @MainActor () -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = file.deletingLastPathComponent()
        panel.message = String(localized: "Um den Quelltext zu finden, braucht Leser einmal Zugriff auf den Ordner mit „\(file.lastPathComponent)“. Wählst du einen Ordner darüber, gilt das für alle Projekte darin.")
        panel.prompt = String(localized: "Zugriff erlauben")
        let handle: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            MainActor.assumeIsolated {
                guard let self else { return }
                guard Self.contains(url.path, file) else {
                    self.alert(String(localized: "„\(file.lastPathComponent)“ liegt nicht in diesem Ordner."),
                               String(localized: "Wähle den Ordner, in dem auch das PDF-Dokument liegt, oder einen darüber."), in: window)
                    return
                }
                self.remember(url, as: url.path)
                // Not again for the same file: if it cannot be read now, the folder is not why.
                if FileManager.default.isReadableFile(atPath: file.path) {
                    proceed()
                } else {
                    self.alert(String(localized: "„\(file.lastPathComponent)“ konnte nicht gelesen werden."), "", in: window)
                }
            }
        }
        if let window {
            panel.beginSheetModal(for: window, completionHandler: handle)
        } else {
            handle(panel.runModal())
        }
    }

    private func remember(_ folder: URL, as path: String) {
        guard let data = try? folder.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                                                  includingResourceValuesForKeys: nil, relativeTo: nil) else { return }
        folders[path] = data
        UserDefaults.standard.set(folders, forKey: Self.foldersKey)
    }

    func forget(_ path: String) {
        opened.removeValue(forKey: path)?.stopAccessingSecurityScopedResource()
        folders[path] = nil
        UserDefaults.standard.set(folders, forKey: Self.foldersKey)
    }

    private func alert(_ message: String, _ explanation: String, in window: NSWindow?) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = explanation
        if let window {
            // A panel that was just closed is still attached for a moment.
            DispatchQueue.main.async { alert.beginSheetModal(for: window) }
        } else {
            alert.runModal()
        }
    }
}

// MARK: - Editors

/// The editors Leser can open a source file in at a line. Each has a kind of address for that;
/// any other editor with one can be used with an address of the user's own.
enum SourceEditor: String, CaseIterable, Identifiable {
    case bleistift, visualStudioCode, intelliJ, pyCharm, phpStorm, textMate, bbEdit, custom

    static let key = "sourceEditor"
    static let templateKey = "sourceEditorAddress"
    static let filePlaceholder = "{datei}", linePlaceholder = "{zeile}"
    /// Accepted as well, whatever the language of the app.
    private static let englishPlaceholders = ["{file}": filePlaceholder, "{line}": linePlaceholder]

    var id: String { rawValue }

    /// Names of programs, the same in every language.
    var name: String {
        switch self {
        case .bleistift: "Bleistift"
        case .visualStudioCode: "Visual Studio Code"
        case .intelliJ: "IntelliJ IDEA"
        case .pyCharm: "PyCharm"
        case .phpStorm: "PhpStorm"
        case .textMate: "TextMate"
        case .bbEdit: "BBEdit"
        case .custom: String(localized: "Anderer Editor")
        }
    }

    private var template: String {
        switch self {
        case .bleistift: "bleistift://open?file={datei}&line={zeile}"
        case .visualStudioCode: "vscode://file{datei}:{zeile}"
        case .intelliJ: "idea://open?file={datei}&line={zeile}"
        case .pyCharm: "pycharm://open?file={datei}&line={zeile}"
        case .phpStorm: "phpstorm://open?file={datei}&line={zeile}"
        case .textMate: "txmt://open?url=file://{datei}&line={zeile}"
        case .bbEdit: "x-bbedit://open?url=file://{datei}&line={zeile}"
        case .custom: UserDefaults.standard.string(forKey: Self.templateKey) ?? ""
        }
    }

    /// The address that opens a file at a line.
    func url(path: String, line: Int) -> URL? { Self.url(from: template, path: path, line: line) }

    /// Fills in an address. Nil without a placeholder for the file, or if it is no address.
    static func url(from template: String, path: String, line: Int) -> URL? {
        var address = template.trimmingCharacters(in: .whitespacesAndNewlines)
        for (english, placeholder) in englishPlaceholders {
            address = address.replacingOccurrences(of: english, with: placeholder)
        }
        // Everything but plain letters is encoded, so that no file name changes the address.
        var plain = CharacterSet(charactersIn: "/-._~")
        plain.insert(charactersIn: "a"..."z")
        plain.insert(charactersIn: "A"..."Z")
        plain.insert(charactersIn: "0"..."9")
        guard address.contains(filePlaceholder),
              let path = path.precomposedStringWithCanonicalMapping.addingPercentEncoding(withAllowedCharacters: plain)
        else { return nil }
        address = address.replacingOccurrences(of: filePlaceholder, with: path)
            .replacingOccurrences(of: linePlaceholder, with: String(line))
        guard let url = URL(string: address, encodingInvalidCharacters: false), let scheme = url.scheme,
              !["file", "http", "https"].contains(scheme.lowercased())
        else { return nil }
        return url
    }

    /// The free community editions, no longer released, are programs of their own.
    private var bundleIdentifiers: [String] {
        switch self {
        case .bleistift: ["com.stefanradermacher.bleistift"]
        case .visualStudioCode: ["com.microsoft.VSCode"]
        case .intelliJ: ["com.jetbrains.intellij", "com.jetbrains.intellij.ce"]
        case .pyCharm: ["com.jetbrains.pycharm", "com.jetbrains.pycharm.ce"]
        case .phpStorm: ["com.jetbrains.PhpStorm"]
        case .textMate: ["com.macromates.TextMate"]
        case .bbEdit: ["com.barebones.bbedit"]
        case .custom: []
        }
    }

    /// Where the editor is. Not simply the program that opens its addresses: BBEdit, for one,
    /// takes those of TextMate as well.
    var application: URL? {
        if self != .custom {
            return bundleIdentifiers.lazy.compactMap(NSWorkspace.shared.urlForApplication(withBundleIdentifier:)).first
        }
        return url(path: "/", line: 1).flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) }
    }

    var isInstalled: Bool { application != nil }

    /// The editor chosen in the settings; until then the first one that is installed.
    static var current: SourceEditor {
        UserDefaults.standard.string(forKey: key).flatMap(SourceEditor.init) ?? suggested
    }

    static var suggested: SourceEditor {
        allCases.first { $0 != .custom && $0.isInstalled } ?? .visualStudioCode
    }
}

// MARK: - Settings

/// The settings for documents made with LaTeX: the editor for their source, and the folders
/// Leser may read.
struct SourceSettings: View {
    @AppStorage(SourceEditor.key) private var editor = SourceEditor.suggested.rawValue
    @AppStorage(SourceEditor.templateKey) private var template = ""
    private let jump = SourceJump.shared

    var body: some View {
        SettingsTab {
            Section {
                Picker("Quelltext öffnen in", selection: $editor) {
                    ForEach(SourceEditor.allCases) { Text($0.name).tag($0.rawValue) }
                }
                if editor == SourceEditor.custom.rawValue {
                    TextField("Adresse", text: $template, prompt: Text("editor://open?file={datei}&line={zeile}"))
                        .autocorrectionDisabled()
                }
                if !(SourceEditor(rawValue: editor)?.isInstalled ?? false) {
                    Label {
                        if editor == SourceEditor.custom.rawValue {
                            Text("Kein Programm auf diesem Mac öffnet diese Adresse.")
                        } else {
                            Text("Dieser Editor ist auf diesem Mac nicht installiert.")
                        }
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .foregroundStyle(.secondary)
                }
            } footer: {
                SettingsFooter(editor == SourceEditor.custom.rawValue
                    ? "Die Adresse, mit der dein Editor eine Datei öffnet. Leser setzt für {datei} den Pfad der Datei ein und für {zeile} die Zeile."
                    : "Ein Klick mit ⇧⌘ in ein PDF, das mit LaTeX entstanden ist, öffnet die Stelle im Quelltext. Das Dokument muss dafür mit der Option „-synctex=1“ übersetzt sein.")
            }
            EditorSetup(editor: SourceEditor(rawValue: editor) ?? .suggested)
            Section("Ordner mit Zugriff") {
                if jump.folders.isEmpty {
                    Text("Noch keine Ordner")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(jump.folders.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }, id: \.self) { path in
                        LabeledContent {
                            Button("Entfernen") { jump.forget(path) }
                        } label: {
                            Text((path as NSString).lastPathComponent)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(path)
                        }
                    }
                }
            }
        }
    }
}
