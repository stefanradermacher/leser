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

/// User settings, stored in UserDefaults.
enum Preferences {
    static let layoutKey = "openLayout"
    static let zoomKey = "openZoom"
    static let sidebarKey = "openSidebar"
    static let sidebarContentKey = "sidebarContent"
    static let tabbingKey = "tabbing"
    static let rememberPositionKey = "rememberPosition"
    static let showSingleTabBarKey = "showSingleTabBar"
    static let reloadOnChangeKey = "reloadOnChange"
    static let searchFromCurrentPageKey = "searchFromCurrentPage"
    private static let positionsKey = "readingPositions"

    /// Value of `layoutKey` meaning "use the layout chosen last".
    static let lastUsedLayout = "last"

    static func register() {
        UserDefaults.standard.register(defaults: [
            layoutKey: lastUsedLayout,
            zoomKey: ZoomPreference.width.rawValue,
            sidebarKey: SidebarPreference.automatic.rawValue,
            sidebarContentKey: SidebarContentPreference.outline.rawValue,
            tabbingKey: TabbingPreference.system.rawValue,
            rememberPositionKey: true,
            showSingleTabBarKey: false,
            reloadOnChangeKey: true,
            searchFromCurrentPageKey: true,
            BookmarkPreferences.showKey: true,
            PageTone.sepiaKey: false,
            OtherDocuments.openingKey: OtherDocumentOpening.tab.rawValue,
        ])
    }

    private static func string(_ key: String) -> String {
        UserDefaults.standard.string(forKey: key) ?? ""
    }

    static var openLayout: PageLayout {
        PageLayout(rawValue: string(layoutKey)) ?? PageLayout.preferred
    }

    static var openZoom: ZoomPreference {
        ZoomPreference(rawValue: string(zoomKey)) ?? .width
    }

    static var openSidebar: SidebarPreference {
        SidebarPreference(rawValue: string(sidebarKey)) ?? .automatic
    }

    static var sidebarContent: SidebarContentPreference {
        SidebarContentPreference(rawValue: string(sidebarContentKey)) ?? .outline
    }

    static var tabbing: TabbingPreference {
        TabbingPreference(rawValue: string(tabbingKey)) ?? .system
    }

    static var showSingleTabBar: Bool {
        UserDefaults.standard.bool(forKey: showSingleTabBarKey)
    }

    static var reloadOnChange: Bool {
        UserDefaults.standard.bool(forKey: reloadOnChangeKey)
    }

    static var searchFromCurrentPage: Bool {
        UserDefaults.standard.bool(forKey: searchFromCurrentPageKey)
    }

    static var rememberPosition: Bool {
        UserDefaults.standard.bool(forKey: rememberPositionKey)
    }

    // MARK: Reading positions

    struct ReadingPosition: Codable {
        var page: Int
        var x: Double
        var y: Double
        var date: Date
        /// The second view, if the window was split showing the same document. Missing in
        /// positions stored by older versions, which decode as not split.
        var split: SplitPosition?
        /// The text there, to find the place in a new version of the document.
        var anchor: TextAnchor?
    }

    struct SplitPosition: Codable {
        var page: Int
        var x: Double
        var y: Double
        var axis: String
        var secondaryActive: Bool
        var anchor: TextAnchor?
    }

    private static let maxStoredPositions = 200

    /// The reading position stored for a document, see `DocumentKey`. Positions stored by older
    /// versions under the file path move to the document's key the first time it is opened, so
    /// the paths, with the user's name in them, disappear over time.
    static func readingPosition(for key: String, legacyPath: String?) -> ReadingPosition? {
        var all = positions()
        if let position = all[key] { return position }
        guard let legacyPath, let position = all.removeValue(forKey: legacyPath) else { return nil }
        all[key] = position
        store(all)
        return position
    }

    static func setReadingPosition(_ position: ReadingPosition, for key: String) {
        var all = positions()
        all[key] = position
        if all.count > maxStoredPositions {
            // Forget the documents read longest ago.
            let oldest = all.sorted { $0.value.date < $1.value.date }.prefix(all.count - maxStoredPositions)
            oldest.forEach { all.removeValue(forKey: $0.key) }
        }
        store(all)
    }

    private static func store(_ all: [String: ReadingPosition]) {
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: positionsKey)
        }
    }

    static func removeReadingPosition(for key: String) {
        var all = positions()
        if all.removeValue(forKey: key) != nil { store(all) }
    }

    @MainActor
    static func forgetReadingPositions() {
        UserDefaults.standard.removeObject(forKey: positionsKey)
        let bookmarked = BookmarkList.keys()
        DocumentHistory.forget { !bookmarked.contains($0) }
    }

    private static func positions() -> [String: ReadingPosition] {
        guard let data = UserDefaults.standard.data(forKey: positionsKey) else { return [:] }
        return (try? JSONDecoder().decode([String: ReadingPosition].self, from: data)) ?? [:]
    }
}

enum ZoomPreference: String, CaseIterable, Identifiable {
    case width, height, page, actual

    var id: Self { self }

    var title: String {
        switch self {
        case .width: String(localized: "Seitenbreite")
        case .height: String(localized: "Seitenhöhe")
        case .page: String(localized: "Ganze Seite")
        case .actual: String(localized: "Originalgröße (100 %)")
        }
    }

    var fitMode: FitMode {
        switch self {
        case .width: .width
        case .height: .height
        case .page: .page
        case .actual: .none
        }
    }
}

enum SidebarPreference: String, CaseIterable, Identifiable {
    case automatic, always, never

    var id: Self { self }

    var title: String {
        switch self {
        case .automatic: String(localized: "Wenn das Dokument eine Gliederung hat")
        case .always: String(localized: "Immer")
        case .never: String(localized: "Nie")
        }
    }
}

enum SidebarContentPreference: String, CaseIterable, Identifiable {
    case outline, thumbnails

    var id: Self { self }

    var title: String {
        switch self {
        case .outline: String(localized: "Gliederung, sonst Miniaturen")
        case .thumbnails: String(localized: "Miniaturen")
        }
    }

    /// What the sidebar of a newly opened document shows.
    func mode(hasOutline: Bool) -> SidebarMode {
        self == .outline && hasOutline ? .outline : .thumbnails
    }
}

enum TabbingPreference: String, CaseIterable, Identifiable {
    case system, tabs, windows

    var id: Self { self }

    var title: String {
        switch self {
        case .system: String(localized: "Wie in den Systemeinstellungen")
        case .tabs: String(localized: "Als Tab im vorhandenen Fenster")
        case .windows: String(localized: "In einem neuen Fenster")
        }
    }

    var tabbingMode: NSWindow.TabbingMode {
        switch self {
        case .system: .automatic
        case .tabs: .preferred
        case .windows: .disallowed
        }
    }
}

/// The settings window: tabs in its toolbar, as in other Mac apps, each as tall as its content.
struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettings()
                .tabItem { Label("Allgemein", systemImage: "gearshape") }
            AppearanceSettings()
                .tabItem { Label("Darstellung", systemImage: "doc.richtext") }
            ReferenceSettings()
                .tabItem { Label("Verweise", systemImage: "link") }
            SourceSettings()
                .tabItem { Label("LaTeX", image: "TeX") }
        }
    }
}

/// A tab of the settings, as wide as all of them and as tall as its content, so that
/// nothing scrolls and no scroller appears.
struct SettingsTab<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        Form { content }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .frame(width: 520)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A short explanation below a setting.
struct SettingsFooter: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
    }
}

private struct GeneralSettings: View {
    @AppStorage(Preferences.tabbingKey) private var tabbing = TabbingPreference.system.rawValue
    @AppStorage(Preferences.rememberPositionKey) private var rememberPosition = true
    @AppStorage(Preferences.showSingleTabBarKey) private var showSingleTabBar = false
    @AppStorage(Preferences.reloadOnChangeKey) private var reloadOnChange = true
    @AppStorage(Preferences.searchFromCurrentPageKey) private var searchFromCurrentPage = true

    var body: some View {
        SettingsTab {
            Section {
                DefaultAppSettingsRow()
            } footer: {
                DefaultAppSettingsFooter()
            }
            Section {
                Picker("Neue Dokumente öffnen", selection: $tabbing) {
                    ForEach(TabbingPreference.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Toggle("Tableiste auch bei nur einem Dokument anzeigen", isOn: $showSingleTabBar)
                    .onChange(of: showSingleTabBar) { TabBarKeeper.updateAll() }
            }
            Section {
                Toggle("An der zuletzt gelesenen Stelle weiterlesen", isOn: $rememberPosition)
                    .onChange(of: rememberPosition) { _, remember in
                        if !remember { Preferences.forgetReadingPositions() }
                    }
            } footer: {
                SettingsFooter("Leser merkt sich für jedes Dokument die Seite, auf der du zuletzt warst. Beim Ausschalten werden alle gespeicherten Stellen gelöscht.")
            }
            Section {
                Toggle("Dokument neu laden, wenn sich die Datei ändert", isOn: $reloadOnChange)
            } footer: {
                SettingsFooter("Praktisch für PDFs, die ein anderes Programm erzeugt, etwa beim Export oder mit LaTeX. Seite, Zoom und Anzeige bleiben dabei erhalten.")
            }
            Section {
                Toggle("Suche auf der aktuellen Seite beginnen", isOn: $searchFromCurrentPage)
            } footer: {
                SettingsFooter("Leser zeigt den ersten Treffer auf der aktuellen Seite oder danach und erst dann die davor. Ausgeschaltet beginnt die Suche immer am Anfang des Dokuments.")
            }
        }
    }
}

private struct AppearanceSettings: View {
    @AppStorage(Preferences.layoutKey) private var layout = Preferences.lastUsedLayout
    @AppStorage(Preferences.zoomKey) private var zoom = ZoomPreference.width.rawValue
    @AppStorage(Preferences.sidebarKey) private var sidebar = SidebarPreference.automatic.rawValue
    @AppStorage(Preferences.sidebarContentKey) private var sidebarContent = SidebarContentPreference.outline.rawValue
    @AppStorage(PageTone.sepiaKey) private var sepia = false

    var body: some View {
        SettingsTab {
            Section("Beim Öffnen eines Dokuments") {
                Picker("Anzeige", selection: $layout) {
                    Text("Zuletzt verwendet").tag(Preferences.lastUsedLayout)
                    Divider()
                    ForEach(PageLayout.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Picker("Zoom", selection: $zoom) {
                    ForEach(ZoomPreference.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Picker("Seitenleiste anzeigen", selection: $sidebar) {
                    ForEach(SidebarPreference.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Picker("Seitenleiste zeigt", selection: $sidebarContent) {
                    ForEach(SidebarContentPreference.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .disabled(sidebar == SidebarPreference.never.rawValue)
            }
            Section {
                Toggle("Seiten in Sepia anzeigen", isOn: $sepia)
            } footer: {
                SettingsFooter("Tönt die Seiten wie warmes Papier, angenehmer für langes Lesen. Drucken und Kopieren bleiben unverändert.")
            }
        }
    }
}
