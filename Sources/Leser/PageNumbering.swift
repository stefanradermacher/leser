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

import Observation
import ObjectiveC
import os
import PDFKit

/// The page numbers of a document as printed on its pages.
///
/// A PDF can say how its pages are numbered, with page labels; then those count. Many do not,
/// although they have a cover or front matter before page 1, or are a part of something longer.
/// For these, the numbers printed at the top or bottom of the pages tell how far they are off
/// the positions, or the reader says so in the document information.
@MainActor
@Observable
final class PageNumbering: NSObject, PDFDocumentDelegate {
    /// The numbering of a document, the same for every view of it.
    static func of(_ document: PDFDocument) -> PageNumbering {
        if let numbering = document.numbering { return numbering }
        return PageNumbering(document)
    }

    /// The labels of all pages: as the PDF has them, otherwise the printed numbers where they
    /// are known, otherwise the positions.
    private(set) var labels: [String]
    /// Incremented when the labels change.
    private(set) var revision = 0
    /// Whether the PDF sets page labels.
    let hasLabels: Bool
    /// How many pages come before the one numbered 1; negative for a part of something longer.
    private(set) var offset: Int?
    /// Whether the reader has given the offset.
    var isManual: Bool { manual != nil }

    @ObservationIgnored private weak var document: PDFDocument?
    private var manual: Int?
    @ObservationIgnored private var detected: Int?
    @ObservationIgnored private var didDetect = false
    @ObservationIgnored private var key: String?
    @ObservationIgnored private var printed: [Int: PrintedNumbers] = [:]
    /// Labels differing from PDFKit's, for `NumberedPage`, which PDFKit may ask on any thread.
    @ObservationIgnored fileprivate nonisolated let ownLabels = OSAllocatedUnfairLock<[String]?>(initialState: nil)

    private init(_ document: PDFDocument) {
        self.document = document
        let hasLabels = Self.hasPageLabels(document)
        self.hasLabels = hasLabels
        labels = (0..<document.pageCount).map { (hasLabels ? document.page(at: $0)?.label : nil) ?? "\($0 + 1)" }
        super.init()
        // The document keeps its delegate only weakly.
        objc_setAssociatedObject(document, &PDFDocument.numberingKey, self, .OBJC_ASSOCIATION_RETAIN)
        if !hasLabels { document.delegate = self }
    }

    nonisolated func classForPage() -> AnyClass { NumberedPage.self }

    private static func hasPageLabels(_ document: PDFDocument) -> Bool {
        guard let catalog = document.documentRef?.catalog else { return false }
        var labels: CGPDFDictionaryRef?
        return CGPDFDictionaryGetDictionary(catalog, "PageLabels", &labels)
    }

    // MARK: Looking up

    func label(at index: Int) -> String {
        labels.indices.contains(index) ? labels[index] : "\(index + 1)"
    }

    /// The index of the page with a number, as a reference gives it. Better none than a wrong
    /// one: a page that shows another number is not it, and while nothing is known about the
    /// numbers, the page at that position has to show it.
    func index(ofNumber number: Int) -> Int? {
        if hasLabels { return labels.firstIndex(of: String(number)) }
        detect()
        guard let document, number > 0 else { return nil }
        let index = number + (offset ?? 0) - 1
        guard (0..<document.pageCount).contains(index) else { return nil }
        if isManual { return index }
        let numbers = numbers(onPage: index)
        if offset == nil { return numbers.alone.contains(number) ? index : nil }
        return numbers.alone.isEmpty || numbers.any.contains(number) ? index : nil
    }

    // MARK: The printed numbers

    /// At most this many pages are looked at, spread over the document.
    private static let sampleSize = 60

    private var sample: [Int] {
        let count = document?.pageCount ?? 0
        return count <= Self.sampleSize ? Array(0..<count) : (0..<Self.sampleSize).map { $0 * count / Self.sampleSize }
    }

    /// Reads the numbers off the pages, once.
    func detect() {
        guard !hasLabels, !didDetect else { return }
        finishDetecting()
    }

    /// The same in pieces that leave the app usable meanwhile.
    func detectInBackground() async {
        guard !hasLabels, !didDetect else { return }
        for index in sample {
            _ = numbers(onPage: index)
            await Task.yield()
            if didDetect { return }
        }
        finishDetecting()
    }

    private func finishDetecting() {
        didDetect = true
        let sample = sample
        detected = Self.offset(of: sample.map { ($0, numbers(onPage: $0).any) })
        update()
    }

    /// The offset most pages agree on. A running number is hard to mistake for something else,
    /// so some pages may have none, or other numbers at their edges.
    static func offset(of pages: [(index: Int, numbers: Set<Int>)]) -> Int? {
        var votes: [Int: Int] = [:]
        for page in pages {
            for number in page.numbers { votes[page.index + 1 - number, default: 0] += 1 }
        }
        let ranked = votes.sorted { $0.value != $1.value ? $0.value > $1.value : abs($0.key) < abs($1.key) }
        guard let best = ranked.first, best.value >= 3, best.value * 5 >= pages.count * 2 else { return nil }
        // Numbers starting again with every chapter, for instance: none of them is the one.
        if ranked.count > 1, ranked[1].value * 2 > best.value { return nil }
        return best.key
    }

    private struct PrintedNumbers {
        /// Numbers standing on a line of their own.
        var alone: Set<Int> = []
        /// Those, and numbers at the start or end of a line, next to a running head.
        var any: Set<Int> = []
        /// Roman numerals, with the way they are written.
        var roman: [Int: String] = [:]
    }

    private func numbers(onPage index: Int) -> PrintedNumbers {
        if let known = printed[index] { return known }
        let lines = (document?.page(at: index)?.string ?? "").split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .reduce(into: [String]()) { lines, line in
                // Left out: rows of digits too long for a page number or in groups, and lines
                // repeated right away, as a shop's watermark leaves them at the edges of the text.
                let isMark = line.allSatisfy { $0.isNumber || $0 == " " }
                    && (line.contains(" ") || line.count > 4 && Self.numbersAlone(line).count < 2)
                if !line.isEmpty, !isMark, line != lines.last { lines.append(line) }
            }
        var found = PrintedNumbers()
        for line in lines.count <= 6 ? lines : Array(lines.prefix(3) + lines.suffix(3)) {
            found.alone.formUnion(Self.numbersAlone(line))
            let words = line.split(separator: " ")
            for word in Set([words.first, words.last].compactMap { $0 }) {
                let bare = word.trimmingCharacters(in: CharacterSet(charactersIn: "-–—|·•.[]()"))
                if bare.count <= 5, bare.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(bare), number > 0 {
                    found.any.insert(number)
                }
                // "I" is a word as well, so capitals have to stand alone.
                if words.count == 1 || bare == bare.lowercased(), let number = Self.number(roman: bare) {
                    found.roman[number] = bare
                }
            }
        }
        found.any.formUnion(found.alone)
        printed[index] = found
        return found
    }

    /// The page number a line can stand for if it holds nothing but a number. Some documents
    /// have the number in their text twice, drawn on top of each other, so "1919" can be 19
    /// as well – and "33" can be 3.
    private static func numbersAlone(_ line: String) -> [Int] {
        guard !line.isEmpty, line.count <= 8, line.allSatisfy(\.isASCII), let number = Int(line), number > 0
        else { return [] }
        let half = line.prefix(line.count / 2)
        if line.count.isMultiple(of: 2), half == line.suffix(line.count / 2), let single = Int(half) {
            return [number, single]
        }
        return [number]
    }

    // MARK: Making the labels

    private func update() {
        guard !hasLabels, let document else { return }
        offset = manual ?? detected
        let labels = Self.labels(count: document.pageCount, offset: offset ?? 0, roman: romanNumbering(before: offset ?? 0))
        guard labels != self.labels else { return }
        ownLabels.withLock { $0 = labels }
        self.labels = labels
        revision += 1
    }

    /// The numbering of the front matter, if it has roman numerals: the pages before the one
    /// numbered i, and whether they are capitals.
    private func romanNumbering(before offset: Int) -> (offset: Int, capitals: Bool)? {
        guard offset > 1 else { return nil }
        let front = (0..<min(offset, Self.sampleSize)).map { ($0, numbers(onPage: $0).roman) }
        var votes: [Int: Int] = [:]
        for (index, numerals) in front { for number in numerals.keys { votes[index + 1 - number, default: 0] += 1 } }
        guard let best = votes.max(by: { ($0.value, $1.key) < ($1.value, $0.key) }), best.value >= 2, best.key >= 0
        else { return nil }
        let written = front.compactMap { $0.1[$0.0 + 1 - best.key] }
        return (best.key, written.allSatisfy { $0 == $0.uppercased() })
    }

    /// Pages before the numbered ones get their position in brackets, so that it is not taken
    /// for the number of another page.
    static func labels(count: Int, offset: Int, roman: (offset: Int, capitals: Bool)?) -> [String] {
        (0..<count).map { index in
            let number = index + 1 - offset
            if number > 0 { return "\(number)" }
            if let roman, index >= roman.offset {
                let numeral = numeral(index + 1 - roman.offset)
                return roman.capitals ? numeral.uppercased() : numeral
            }
            return "(\(index + 1))"
        }
    }

    private static let numerals: [(Int, String)] = [(100, "c"), (90, "xc"), (50, "l"), (40, "xl"), (10, "x"), (9, "ix"), (5, "v"), (4, "iv"), (1, "i")]

    static func numeral(_ number: Int) -> String {
        var rest = number, text = ""
        for (value, letters) in numerals { while rest >= value { text += letters; rest -= value } }
        return text
    }

    static func number(roman text: String) -> Int? {
        let text = text.lowercased()
        guard !text.isEmpty, text.count <= 8 else { return nil }
        var rest = Substring(text), number = 0
        for (value, letters) in numerals { while rest.hasPrefix(letters) { number += value; rest = rest.dropFirst(letters.count) } }
        return rest.isEmpty && numeral(number) == text ? number : nil
    }

    // MARK: Given by the reader

    private static let storageKey = "pageNumberOffsets"

    private static var stored: [String: Int] {
        get { UserDefaults.standard.dictionary(forKey: storageKey) as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: storageKey) }
    }

    /// Takes up what the reader has given for the document, see `DocumentKey`.
    func useStored(for key: String?) {
        self.key = key
        let given = key.flatMap { Self.stored[$0] }
        guard given != manual else { return }
        manual = given
        update()
    }

    /// The reader says which number a page has; nil goes back to the numbers read off the pages.
    func setNumber(_ number: Int?, ofPage index: Int) {
        manual = number.map { index + 1 - $0 }
        if let key { Self.stored[key] = manual }
        if manual == nil { detect() }
        update()
    }

    /// A new version of the document keeps what the reader has given.
    static func carryOver(from old: String?, to new: String?) {
        guard let old, let new, old != new, let given = stored[old], stored[new] == nil else { return }
        stored[new] = given
    }
}

/// A page that gives its printed number as its label, for PDFKit's thumbnails for instance.
final class NumberedPage: PDFPage {
    override var label: String? {
        guard let document, let labels = document.numbering?.ownLabels.withLock({ $0 }) else { return super.label }
        let index = document.index(for: self)
        return labels.indices.contains(index) ? labels[index] : super.label
    }
}

private extension PDFDocument {
    nonisolated(unsafe) static var numberingKey = 0
    var numbering: PageNumbering? { objc_getAssociatedObject(self, &Self.numberingKey) as? PageNumbering }
}
