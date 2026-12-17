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

import CryptoKit
import Foundation
import PDFKit

/// The text at a place in a document, to find the place again in a new version of it: a PDF
/// made anew, by LaTeX for instance, may have pages more or fewer before it.
///
/// Kept are a few lines from the place on. They are looked for one by one, so the place is
/// still found when a line has been edited or the lines break differently. Only letters count,
/// as numbers change when chapters or figures are added.
struct TextAnchor: Codable, Hashable {
    struct Line: Codable, Hashable {
        var letters: String
        /// How far the upper edge of the line is above the place, negative for below.
        var offset: Double
    }

    var lines: [Line]

    /// What finding a line counts: long ones say more than short ones, up to a limit.
    static func weight(_ letters: String) -> Int { min(letters.utf16.count, 40) }
    var weight: Int { lines.reduce(0) { $0 + Self.weight($1.letters) } }
}

/// The text of a document, searched for anchors. Pages are read when first needed.
@MainActor
final class AnchorSearch {
    struct Place: Equatable {
        var page: Int
        var y: Double
        /// How much of the anchor was found there, from 0 to 1.
        var share: Double
    }

    private struct PageText {
        let letters: NSString
        /// Where each letter is in the text of the page.
        let positions: [Int]
    }

    private static let linesPerAnchor = 5
    private let document: PDFDocument
    private var pages: [Int: PageText] = [:]

    init(_ document: PDFDocument) { self.document = document }

    /// The anchor for a place, nil where there is no text at or below it on the page.
    func anchor(page index: Int, point: CGPoint) -> TextAnchor? {
        guard let page = document.page(at: index), let text = page.string as NSString? else { return nil }
        var lines: [TextAnchor.Line] = []
        var start = 0
        while start < text.length, lines.count < Self.linesPerAnchor {
            let range = text.lineRange(for: NSRange(location: start, length: 0))
            start = range.upperBound
            let letters = Self.letters(of: text.substring(with: range)).text
            guard letters.utf16.count >= 4, let bounds = page.selection(for: range)?.bounds(for: page) else { continue }
            // The first line is the one at the place, in the same column; the ones after it
            // are those that follow in the text.
            if lines.isEmpty, bounds.maxX < point.x || bounds.midY > point.y + 2 { continue }
            lines.append(.init(letters: letters, offset: bounds.maxY - point.y))
        }
        return lines.isEmpty ? nil : TextAnchor(lines: lines)
    }

    /// Where an anchor is now: on the page with most of its lines, of several the one closest
    /// to where it was. Nil if less than half is found, or not within the time given.
    func place(of anchor: TextAnchor, near page: Int, limit: Duration = .milliseconds(400)) -> Place? {
        let end = ContinuousClock.now + limit
        var best: (page: Int, found: Int)?
        for index in pageOrder(around: page) {
            let found = found(anchor, onPage: index)
            if found > best?.found ?? 0 { best = (index, found) }
            if found == anchor.weight { break }
            if ContinuousClock.now > end { return nil }
        }
        return best.flatMap { place(of: anchor, onPage: $0.page, found: $0.found) }
    }

    /// The same without a limit, in pieces that leave the app usable meanwhile.
    func placeInBackground(of anchor: TextAnchor, near page: Int) async -> Place? {
        var best: (page: Int, found: Int)?
        for index in pageOrder(around: page) {
            let found = found(anchor, onPage: index)
            if found > best?.found ?? 0 { best = (index, found) }
            if found == anchor.weight { break }
            await Task.yield()
            if Task.isCancelled { return nil }
        }
        return best.flatMap { place(of: anchor, onPage: $0.page, found: $0.found) }
    }

    private func pageOrder(around page: Int) -> [Int] {
        let count = document.pageCount
        guard count > 0 else { return [] }
        let page = min(max(page, 0), count - 1)
        return [page] + (1...count).flatMap { [page + $0, page - $0] }.filter { (0..<count).contains($0) }
    }

    private func found(_ anchor: TextAnchor, onPage index: Int) -> Int {
        guard let text = text(ofPage: index) else { return 0 }
        return anchor.lines.reduce(0) { sum, line in
            let range = text.letters.range(of: line.letters, options: .literal)
            return range.location == NSNotFound ? sum : sum + TextAnchor.weight(line.letters)
        }
    }

    private func place(of anchor: TextAnchor, onPage index: Int, found: Int) -> Place? {
        // A single short line may stand anywhere; it takes most of the text to be sure.
        guard found * 2 >= anchor.weight, let text = text(ofPage: index),
              let page = document.page(at: index), let string = page.string as NSString? else { return nil }
        for line in anchor.lines {
            let range = text.letters.range(of: line.letters, options: .literal)
            guard range.location != NSNotFound else { continue }
            let whole = string.lineRange(for: NSRange(location: text.positions[range.location], length: 0))
            guard let bounds = page.selection(for: whole)?.bounds(for: page) else { continue }
            let sheet = page.bounds(for: .cropBox)
            return Place(page: index, y: min(max(bounds.maxY - line.offset, sheet.minY), sheet.maxY),
                         share: Double(found) / Double(anchor.weight))
        }
        return nil
    }

    private func text(ofPage index: Int) -> PageText? {
        if let text = pages[index] { return text }
        guard let string = document.page(at: index)?.string else { return nil }
        let (letters, positions) = Self.letters(of: string)
        let text = PageText(letters: letters as NSString, positions: positions)
        pages[index] = text
        return text
    }

    private static func letters(of string: String) -> (text: String, positions: [Int]) {
        var letters = String.UnicodeScalarView(), positions: [Int] = [], position = 0
        for scalar in string.unicodeScalars {
            let length = scalar.value > 0xffff ? 2 : 1
            if scalar.properties.isAlphabetic {
                letters.append(scalar)
                for offset in 0..<length { positions.append(position + offset) }
            }
            position += length
        }
        return (String(letters), positions)
    }
}

/// Which document was at which place on the disk, by its key: a PDF made anew gets a new key,
/// but stays the same file. The places are stored as checksums, so no path with the user's
/// name in it is kept.
enum DocumentHistory {
    struct Entry: Codable, Equatable {
        var key: String
        /// Bookmarks or reading position came from the version before. They go on to the next
        /// one, so that making a PDF a hundred times does not leave a hundred copies behind.
        var inherited: Bool
        var date: Date
    }

    static let storageKey = "documentFiles"
    private static let maxEntries = 500

    static func entry(for file: URL) -> Entry? { stored()[name(of: file)] }

    static func record(_ key: String, inherited: Bool, for file: URL) {
        var all = stored()
        let name = name(of: file)
        if let entry = all[name], entry.key == key, entry.inherited || !inherited { return }
        all[name] = Entry(key: key, inherited: inherited, date: .now)
        if all.count > maxEntries {
            all.sorted { $0.value.date < $1.value.date }.prefix(all.count - maxEntries).forEach { all[$0.key] = nil }
        }
        store(all)
    }

    /// Whether the document is known at another place as well, as a copy for instance.
    static func isElsewhere(_ key: String, than file: URL) -> Bool {
        let name = name(of: file)
        return stored().contains { $0.key != name && $0.value.key == key }
    }

    static func forget(where condition: (String) -> Bool) {
        store(stored().filter { !condition($0.value.key) })
    }

    private static func name(of file: URL) -> String {
        let path = file.resolvingSymlinksInPath().path.precomposedStringWithCanonicalMapping
        return SHA256.hash(data: Data(path.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func store(_ all: [String: Entry]) {
        if let data = try? JSONEncoder().encode(all) { UserDefaults.standard.set(data, forKey: storageKey) }
    }

    private static func stored() -> [String: Entry] {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return [:] }
        return (try? JSONDecoder().decode([String: Entry].self, from: data)) ?? [:]
    }
}
