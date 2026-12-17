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

/// Facts about a document, gathered once when the window opens.
struct DocumentInfo {
    struct Entry: Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }

    var file: [Entry] = []
    var metadata: [Entry] = []
    var pages: [Entry] = []
    var security: [Entry] = []
    var location: URL?
    let numbering: PageNumbering
    /// The page shown, whose number the reader can give.
    let pageIndex: Int

    @MainActor
    init(document: PDFDocument, location: URL?, displayName: String, numbering: PageNumbering, pageIndex: Int) {
        self.location = location
        self.numbering = numbering
        self.pageIndex = pageIndex

        // File
        file.append(Entry(label: String(localized: "Name"), value: location?.lastPathComponent ?? displayName))
        if let location {
            file.append(Entry(label: String(localized: "Ort"), value: (location.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath))
            if let values = try? location.resourceValues(forKeys: [.fileSizeKey, .creationDateKey, .contentModificationDateKey]) {
                if let size = values.fileSize {
                    file.append(Entry(label: String(localized: "Größe"), value: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)))
                }
                if let date = values.creationDate { file.append(Entry(label: String(localized: "Erstellt"), value: Self.format(date))) }
                if let date = values.contentModificationDate { file.append(Entry(label: String(localized: "Geändert"), value: Self.format(date))) }
            }
        }

        // Metadata stored in the PDF
        let attributes = document.documentAttributes ?? [:]
        func text(_ key: PDFDocumentAttribute) -> String? {
            let value: String?
            if let list = attributes[key] as? [String] {
                value = list.joined(separator: ", ")
            } else {
                value = attributes[key] as? String
            }
            let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed?.isEmpty == false ? trimmed : nil
        }
        let texts: [(String, PDFDocumentAttribute)] = [
            (String(localized: "Titel"), .titleAttribute),
            (String(localized: "Autor"), .authorAttribute),
            (String(localized: "Thema"), .subjectAttribute),
            (String(localized: "Stichwörter"), .keywordsAttribute),
            (String(localized: "Erstellt mit"), .creatorAttribute),
            (String(localized: "PDF erzeugt mit"), .producerAttribute),
        ]
        for (label, key) in texts {
            if let value = text(key) { metadata.append(Entry(label: label, value: value)) }
        }
        if let date = attributes[PDFDocumentAttribute.creationDateAttribute] as? Date {
            metadata.append(Entry(label: String(localized: "Erstellt am"), value: Self.format(date)))
        }
        if let date = attributes[PDFDocumentAttribute.modificationDateAttribute] as? Date {
            metadata.append(Entry(label: String(localized: "Geändert am"), value: Self.format(date)))
        }
        metadata.append(Entry(label: String(localized: "PDF-Version"), value: "\(document.majorVersion).\(document.minorVersion)"))

        // Pages
        pages.append(Entry(label: String(localized: "Seiten"), value: "\(document.pageCount)"))
        if let size = Self.pageSize(of: document) {
            pages.append(Entry(label: String(localized: "Seitenformat"), value: size))
        }
        pages.append(Entry(label: String(localized: "Gliederung"), value: document.outlineRoot?.numberOfChildren ?? 0 > 0 ? String(localized: "Ja") : String(localized: "Nein")))
        pages.append(Entry(label: String(localized: "Durchsuchbarer Text"), value: Self.hasText(document) ? String(localized: "Ja") : String(localized: "Nein (z. B. eingescannt)")))

        // Security
        security.append(Entry(label: String(localized: "Verschlüsselt"), value: document.isEncrypted ? String(localized: "Ja") : String(localized: "Nein")))
        security.append(Entry(label: String(localized: "Drucken"), value: document.allowsPrinting ? String(localized: "Erlaubt") : String(localized: "Nicht erlaubt")))
        security.append(Entry(label: String(localized: "Text kopieren"), value: document.allowsCopying ? String(localized: "Erlaubt") : String(localized: "Nicht erlaubt")))
    }

    private static func format(_ date: Date) -> String {
        date.formatted(date: .long, time: .shortened)
    }

    /// Size of the first page in millimeters, with the paper name where it matches.
    /// Notes when the pages differ in size.
    private static func pageSize(of document: PDFDocument) -> String? {
        func millimeters(_ page: PDFPage) -> CGSize {
            var size = page.bounds(for: .cropBox).size
            if page.rotation % 180 != 0 { swap(&size.width, &size.height) }
            return CGSize(width: size.width / 72 * 25.4, height: size.height / 72 * 25.4)
        }
        guard let first = document.page(at: 0) else { return nil }
        let size = millimeters(first)
        let width = Int(size.width.rounded()), height = Int(size.height.rounded())
        var text = String(localized: "\(width) × \(height) mm")

        let formats: [(String, CGFloat, CGFloat)] = [
            ("A3", 297, 420), ("A4", 210, 297), ("A5", 148, 210), ("A6", 105, 148),
            ("US Letter", 215.9, 279.4), ("US Legal", 215.9, 355.6),
        ]
        let short = min(size.width, size.height), long = max(size.width, size.height)
        let orientation = size.width > size.height
            ? String(localized: "Querformat") : String(localized: "Hochformat")
        if let format = formats.first(where: { abs($0.1 - short) < 2 && abs($0.2 - long) < 2 }) {
            text += String(localized: " (\(format.0), \(orientation))")
        } else {
            text += String(localized: " (\(orientation))")
        }

        let differs = (1..<min(document.pageCount, 500)).contains { index in
            guard let page = document.page(at: index) else { return false }
            let other = millimeters(page)
            return abs(other.width - size.width) > 1 || abs(other.height - size.height) > 1
        }
        if differs { text += String(localized: ", Seiten unterschiedlich groß") }
        return text
    }

    /// Whether any page has a text layer. Checks every page, not just the first few: a book can
    /// open with scanned pages and still be searchable from page 13 on. The check stops at the
    /// first page with text, and pages without any text are quick to read — about 27 ms for a
    /// thousand of them.
    private static func hasText(_ document: PDFDocument) -> Bool {
        (0..<document.pageCount).contains { index in
            let text = document.page(at: index)?.string ?? ""
            return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}

struct DocumentInfoView: View {
    let info: DocumentInfo
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                section("Datei", info.file)
                section("Dokument", info.metadata)
                section("Seiten", info.pages)
                if !info.numbering.hasLabels {
                    PageNumberSection(numbering: info.numbering, pageIndex: info.pageIndex)
                }
                section("Sicherheit", info.security)
            }
            .formStyle(.grouped)
            .textSelection(.enabled)

            HStack {
                if let location = info.location {
                    Button("Im Finder zeigen") {
                        NSWorkspace.shared.activateFileViewerSelecting([location])
                    }
                }
                Spacer()
                Button("Fertig") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        // Fits into smaller windows too; the list scrolls, the buttons stay visible.
        .frame(width: 480, height: 600)
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ entries: [DocumentInfo.Entry]) -> some View {
        if !entries.isEmpty {
            Section(title) {
                ForEach(entries) { entry in
                    LabeledContent(entry.label) {
                        Text(entry.value)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
        }
    }
}

/// The number of the page shown, for a document that does not say how its pages are numbered.
private struct PageNumberSection: View {
    let numbering: PageNumbering
    let pageIndex: Int

    @State private var input = ""

    /// What the field shows without being edited; nothing on a page before the numbered ones.
    private var current: String {
        let label = numbering.label(at: pageIndex)
        return Int(label) == nil ? "" : label
    }

    private var explanation: LocalizedStringKey {
        if numbering.isManual { return "Von dir festgelegt. Danach richten sich alle Seitenzahlen in diesem Dokument." }
        if numbering.offset != nil { return "Leser hat die Seitenzahlen auf den Seiten erkannt. Stimmt die Zahl nicht, trage die gedruckte ein." }
        return "Leser hat keine gedruckten Seitenzahlen erkannt und zählt die Seiten. Steht auf der Seite eine andere Zahl, trage sie ein."
    }

    var body: some View {
        Section {
            LabeledContent("Zahl auf der aktuellen Seite (\(pageIndex + 1) von \(numbering.labels.count))") {
                HStack {
                    if numbering.isManual {
                        Button("Automatisch") {
                            numbering.setNumber(nil, ofPage: pageIndex)
                            input = current
                        }
                    }
                    TextField("Seitenzahl", text: $input)
                        .labelsHidden()
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(width: 64)
                        .onSubmit(apply)
                }
            }
        } footer: {
            Text(explanation)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            numbering.detect()
            input = current
        }
        .onDisappear(perform: apply)
    }

    private func apply() {
        guard input != current, let number = Int(input.trimmingCharacters(in: .whitespaces)), number > 0 else {
            input = current
            return
        }
        numbering.setNumber(number, ofPage: pageIndex)
        input = current
    }
}
