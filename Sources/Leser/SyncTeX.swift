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

import CoreGraphics
import Foundation

/// The SyncTeX file TeX writes next to a PDF, "thesis.synctex.gz" for "thesis.pdf": for every
/// box TeX set on a page, the source file and the line it comes from. Text, usually compressed.
///
/// A page is a "sheet" of nested boxes. Each line of text is a horizontal box, whose own line
/// number is that of the end of its paragraph; the pieces in it, the spaces between the words
/// above all, carry the lines they were read from. So a place on the page is looked up in two
/// steps: the innermost horizontal box around it, then the piece in it closest to the place.
struct SyncTeX: Sendable {
    struct Source: Equatable, Sendable {
        /// The path as TeX wrote it: absolute in general, relative with some setups.
        let path: String
        /// Counted from 1.
        let line: Int
    }

    /// The source files by the number the boxes give them.
    let inputs: [Int: String]
    /// The main file of the document, read first.
    let mainInput: String?
    private let data: Data
    /// Where the boxes of each page are in `data`, by page number counted from 1.
    private let sheets: [Int: Range<Int>]
    /// Length of a coordinate unit in points of the PDF.
    private let unit: Double
    private let offset: CGPoint

    /// The SyncTeX file of a PDF, if there is one: the newer one, should both forms exist.
    static func file(for pdf: URL) -> URL? {
        let base = pdf.deletingPathExtension()
        return ["synctex.gz", "synctex"].map { base.appendingPathExtension($0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
            .max { modificationDate(of: $0) < modificationDate(of: $1) }
    }

    static func modificationDate(of url: URL) -> Date {
        (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date) ?? .distantPast
    }

    /// Reads a SyncTeX file, compressed or not; nil if it is none or is damaged.
    init?(contents: Data) {
        guard let data = Self.inflated(contents), data.starts(with: Data("SyncTeX Version:".utf8)) else { return nil }
        var inputs: [Int: String] = [:], main: String?
        var sheets: [Int: Range<Int>] = [:]
        var unit = 1.0, magnification = 1000.0, x = 0.0, y = 0.0
        var open: (page: Int, start: Int)?
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            func number(after prefix: String, _ line: Range<Int>) -> Double? {
                guard line.count > prefix.utf8.count, bytes[line].starts(with: prefix.utf8) else { return nil }
                return Double(String(decoding: bytes[line.lowerBound + prefix.utf8.count..<line.upperBound], as: UTF8.self))
            }
            Self.forEachLine(in: bytes, 0..<bytes.count) { line in
                switch bytes[line.lowerBound] {
                case UInt8(ascii: "{"):
                    if let page = Int(String(decoding: bytes[line.dropFirst()], as: UTF8.self)) {
                        open = (page, line.upperBound)
                    }
                case UInt8(ascii: "}"):
                    if let sheet = open { sheets[sheet.page] = sheet.start..<line.lowerBound }
                    open = nil
                case UInt8(ascii: "I"):
                    // "Input:5:/path/chapter.tex", also between and inside the sheets.
                    guard bytes[line].starts(with: "Input:".utf8) else { return }
                    let parts = String(decoding: bytes[line], as: UTF8.self)
                        .split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
                    guard parts.count == 3, let tag = Int(parts[1]), !parts[2].isEmpty else { return }
                    inputs[tag] = String(parts[2])
                    if main == nil { main = String(parts[2]) }
                case UInt8(ascii: "U"): unit = number(after: "Unit:", line) ?? unit
                case UInt8(ascii: "M"): magnification = number(after: "Magnification:", line) ?? magnification
                case UInt8(ascii: "X"): x = number(after: "X Offset:", line) ?? x
                case UInt8(ascii: "Y"): y = number(after: "Y Offset:", line) ?? y
                default: break
                }
            }
        }
        guard !sheets.isEmpty else { return nil }
        self.data = data
        self.inputs = inputs
        self.mainInput = main
        self.sheets = sheets
        // TeX counts in scaled points, 65536 to a point of 1/72.27 inch; PDF in 1/72 inch.
        let point = 65536 * 72.27 / 72
        self.unit = (unit > 0 ? unit : 1) * (magnification > 0 ? magnification : 1000) / 1000 / point
        offset = CGPoint(x: x / point, y: y / point)
    }

    // MARK: Looking up a place

    /// A box or piece on a page, in points from the top left corner.
    private struct Node {
        var tag: Int
        var line: Int
        var rect: CGRect
        /// The horizontal box around it.
        var parent: Int?
        var isLine: Bool
        var isRule: Bool
        /// Holds whole lines itself, like a table or the box around everything on the page.
        var isContainer = false
    }

    /// The source of what is at a place of a page (counted from 1), in points from the top
    /// left corner of the page. Beside the text, the closest line counts.
    func source(onPage page: Int, at place: CGPoint) -> Source? {
        let nodes = nodes(onPage: page)
        var pieces: [Int: [Int]] = [:]
        for (index, node) in nodes.enumerated() {
            if let parent = node.parent { pieces[parent, default: []].append(index) }
        }
        // Boxes without any pieces only hold space.
        let lines = nodes.indices.filter { nodes[$0].isLine && !nodes[$0].isContainer && pieces[$0] != nil && inputs[nodes[$0].tag] != nil }
        func area(_ index: Int) -> CGFloat { nodes[index].rect.width * nodes[index].rect.height }
        let around = lines.filter { nodes[$0].rect.insetBy(dx: -0.5, dy: -0.5).contains(place) }
            .min { area($0) < area($1) }
        let closest = around ?? lines.min {
            let first = Self.distance(from: place, to: nodes[$0].rect), second = Self.distance(from: place, to: nodes[$1].rect)
            return first == second ? area($0) < area($1) : first < second
        }
        guard let closest else { return nil }
        let node = piece(at: place.x, among: (pieces[closest] ?? []).map { nodes[$0] }) ?? nodes[closest]
        guard let path = inputs[node.tag] else { return nil }
        return Source(path: path, line: max(1, node.line))
    }

    /// The piece of a line that tells where the text at `x` comes from. TeX notes a place with the
    /// line of the word before it, so that is the first piece to the right.
    private func piece(at x: CGFloat, among pieces: [Node]) -> Node? {
        // Rules are struts as a rule, invisible and from anywhere.
        var pieces = pieces.filter { !$0.isRule && $0.line > 0 && inputs[$0.tag] != nil }
        // What TeX adds itself at the start of a paragraph carries the line where the paragraph
        // ends. Text runs forward, so a piece comes from no later line than the one after it.
        for index in pieces.indices.dropLast().reversed() where pieces[index].tag == pieces[index + 1].tag {
            pieces[index].line = min(pieces[index].line, pieces[index + 1].line)
        }
        if let inside = pieces.first(where: { $0.rect.minX <= x && x < $0.rect.maxX }) { return inside }
        return pieces.filter { $0.rect.minX >= x }.min { $0.rect.minX < $1.rect.minX }
            ?? pieces.max { $0.rect.maxX < $1.rect.maxX }
    }

    private static func gap(from x: CGFloat, to rect: CGRect) -> CGFloat {
        max(rect.minX - x, x - rect.maxX, 0)
    }

    private static func distance(from place: CGPoint, to rect: CGRect) -> CGFloat {
        let down = max(rect.minY - place.y, place.y - rect.maxY, 0)
        // A line next to the place rather than one above or below it.
        return hypot(gap(from: place.x, to: rect), down * 4)
    }

    private func nodes(onPage page: Int) -> [Node] {
        guard let sheet = sheets[page] else { return [] }
        var nodes: [Node] = []
        // The open boxes, horizontal ones by their index; nil for a vertical one, whose pieces
        // belong to no line.
        var open: [Int?] = []
        var lastV = 0
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            Self.forEachLine(in: bytes, sheet) { line in
                let kind = bytes[line.lowerBound]
                switch kind {
                case UInt8(ascii: ")"), UInt8(ascii: "]"):
                    _ = open.popLast()
                    return
                case UInt8(ascii: "("), UInt8(ascii: "["), UInt8(ascii: "h"), UInt8(ascii: "v"),
                     UInt8(ascii: "x"), UInt8(ascii: "k"), UInt8(ascii: "g"), UInt8(ascii: "$"), UInt8(ascii: "r"):
                    break
                default:
                    return
                }
                // "tag,line[,column]:h,v[:W,H,D]"; "=" for v repeats the one before.
                var groups: [[Int?]] = [[]]
                var value = 0, digits = false, negative = false, repeated = false
                func finish() {
                    groups[groups.count - 1].append(digits ? (negative ? -value : value) : repeated ? lastV : nil)
                    value = 0; digits = false; negative = false; repeated = false
                }
                for index in line.dropFirst() {
                    switch bytes[index] {
                    case let byte where byte >= 48 && byte <= 57:
                        (value, digits) = (value &* 10 &+ Int(byte - 48), true)
                    case UInt8(ascii: "-"): negative = true
                    case UInt8(ascii: "="): repeated = true
                    case UInt8(ascii: ","): finish()
                    case UInt8(ascii: ":"): finish(); groups.append([])
                    default: break
                    }
                }
                finish()
                let opens = kind == UInt8(ascii: "(") || kind == UInt8(ascii: "[")
                guard groups.count >= 2, groups[0].count >= 2, groups[1].count >= 2,
                      let tag = groups[0][0], let number = groups[0][1],
                      let h = groups[1][0], let v = groups[1][1]
                else {
                    if opens { open.append(nil) }
                    return
                }
                lastV = v
                let size = groups.count > 2 ? groups[2] : []
                func length(_ index: Int) -> CGFloat { index < size.count ? CGFloat(Double(size[index] ?? 0) * unit) : 0 }
                let width = length(0), height = length(1), depth = length(2)
                let x = CGFloat(Double(h) * unit) + offset.x, baseline = CGFloat(Double(v) * unit) + offset.y
                let rect = CGRect(x: x, y: baseline - height, width: width, height: height + depth).standardized
                let isLine = kind == UInt8(ascii: "(")
                if isLine, let vertical = open.lastIndex(of: nil) {
                    for case let box? in open[..<vertical] { nodes[box].isContainer = true }
                }
                nodes.append(Node(tag: tag, line: number, rect: rect, parent: open.last ?? nil, isLine: isLine,
                                  isRule: kind == UInt8(ascii: "r")))
                if opens { open.append(isLine ? nodes.count - 1 : nil) }
            }
        }
        return nodes
    }

    // MARK: Reading the file

    private static func forEachLine(in bytes: UnsafeRawBufferPointer, _ range: Range<Int>, _ body: (Range<Int>) -> Void) {
        guard let base = bytes.baseAddress else { return }
        var start = range.lowerBound
        while start < range.upperBound {
            let end = memchr(base + start, 10, range.upperBound - start).map { UnsafeRawPointer($0) - base } ?? range.upperBound
            if end > start { body(start..<end) }
            start = end + 1
        }
    }

    /// The text of a gzip file; data that is not compressed comes back as it is.
    static func inflated(_ data: Data) -> Data? {
        guard data.starts(with: [0x1f, 0x8b]) else { return data }
        let bytes = [UInt8](data.prefix(4096))
        guard data.count > 18, bytes[2] == 8 else { return nil }
        // The header is ten bytes, then what its flags name: extra data, file name, comment
        // and checksum. The last eight bytes are a checksum and the length.
        let flags = bytes[3]
        var start = 10
        if flags & 4 != 0 { start += 2 + Int(bytes[10]) + Int(bytes[11]) << 8 }
        for flag: UInt8 in [8, 16] where flags & flag != 0 {
            guard start < bytes.count, let end = bytes[start...].firstIndex(of: 0) else { return nil }
            start = end + 1
        }
        if flags & 2 != 0 { start += 2 }
        guard start < data.count - 8 else { return nil }
        let body = data.subdata(in: data.startIndex + start..<data.endIndex - 8)
        return try? (body as NSData).decompressed(using: .zlib) as Data
    }
}
