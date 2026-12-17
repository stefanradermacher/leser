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

import PDFKit
import Testing
@testable import Leser

/// The numbers printed on the pages of documents without page labels.
@MainActor
@Suite(.serialized)
struct PageNumberingTests {
    /// Keeps the documents, which a numbering refers to only weakly.
    private final class Keeper { var documents: [PDFDocument] = [] }
    private let keeper = Keeper()

    private func numbering(_ pages: Int, printed: @escaping (Int) -> String?) -> (PageNumbering, PDFDocument) {
        var pdf = TestPDF(texts: Array(repeating: "Text", count: pages))
        pdf.printedNumber = printed
        let document = pdf.document(), numbering = PageNumbering.of(document)
        keeper.documents.append(document)
        numbering.detect()
        return (numbering, document)
    }

    @Test func coverAndRomanNumerals() {
        // A cover, i to iii, then 1, 2, …
        let (numbering, document) = numbering(12) { $0 == 0 ? nil : $0 < 4 ? ["", "i", "ii", "iii"][$0] : "\($0 - 3)" }
        #expect(numbering.offset == 4)
        #expect(Array(numbering.labels.prefix(6)) == ["(1)", "i", "ii", "iii", "1", "2"])
        #expect(numbering.index(ofNumber: 3) == 6)
        #expect(numbering.index(ofNumber: 12) == nil)
        // PDFKit gets the same, for its thumbnails.
        #expect(document.page(at: 6)?.label == "3")
        let model = ViewerModel(document: document, fileURL: nil)
        #expect(model.pageIndex(for: "3") == 6)
        #expect(model.pageIndex(for: "ii") == 2)
        // Not the number of any page: the position, as with page labels.
        #expect(model.pageIndex(for: "12") == 11)
    }

    @Test func frontMatterWithoutNumbers() {
        let (numbering, _) = numbering(8) { $0 < 2 ? nil : "\($0 - 1)" }
        #expect(numbering.labels == ["(1)", "(2)", "1", "2", "3", "4", "5", "6"])
        #expect(Bookmark.pageName("(2)") == Bookmark.pageName("2").replacingOccurrences(of: "2", with: "(2)"))
    }

    @Test func partOfSomethingLonger() {
        let (numbering, _) = numbering(6) { "\($0 + 233)" }
        #expect(numbering.offset == -232)
        #expect(numbering.labels.first == "233")
        #expect(numbering.index(ofNumber: 235) == 2)
        #expect(numbering.index(ofNumber: 2) == nil)
    }

    @Test func numberNextToARunningHead() {
        let (numbering, _) = numbering(10) { $0 < 2 ? nil : $0 % 2 == 0 ? "\($0 - 1) KAPITEL 4. WIND" : "4.2 REGEN – \($0 - 1)" }
        #expect(numbering.offset == 2)
    }

    @Test func pageWithoutNumberInBetween() {
        // The first page of a chapter often shows none.
        let (numbering, _) = numbering(12) { $0 == 0 || $0 == 6 ? nil : "\($0)" }
        #expect(numbering.index(ofNumber: 6) == 6)
    }

    @Test func digitsOfAWatermarkAreSkipped() {
        var pdf = TestPDF(pages: (0..<12).map { index in
            TestPDF.Page(text: [TestPDF.Run(text: "Text\n\(index)\n" + "369\(200 + index)\n" + "1122\(300 + index)\n112\(400 + index)\n77\(1000 + index)")])
        })
        pdf.printedNumber = { _ in nil }
        let document = pdf.document(), numbering = PageNumbering.of(document)
        numbering.detect()
        #expect(numbering.offset == 1)
    }

    @Test func noGuessing() {
        // A watermark counting along in groups of digits.
        #expect(numbering(12) { "369 \($0 + 2)" }.0.offset == nil)
        #expect(numbering(12) { _ in nil }.0.offset == nil)
        // Starting again with every chapter.
        #expect(numbering(12) { "\($0 % 4 + 1)" }.0.offset == nil)
        // The same number on every page, a year for instance.
        #expect(numbering(12) { _ in "2026" }.0.offset == nil)
        #expect(numbering(12) { _ in nil }.0.labels.last == "12")
    }

    @Test func romanNumerals() {
        #expect((1...40).allSatisfy { PageNumbering.number(roman: PageNumbering.numeral($0)) == $0 })
        #expect(PageNumbering.numeral(14) == "xiv")
        #expect(PageNumbering.number(roman: "iix") == nil)
        #expect(PageNumbering.number(roman: "mild") == nil)
    }

    @Test func pageLabelsAreNotTouched() {
        var pdf = TestPDF(texts: Array(repeating: "Text", count: 8))
        pdf.pageLabels = "0 << /S /r >> 2 << /S /D >>"
        pdf.printedNumber = { "\($0 + 50)" }
        let document = pdf.document(), numbering = PageNumbering.of(document)
        numbering.detect()
        #expect(numbering.hasLabels)
        #expect(document.page(at: 2)?.label == "1")
        #expect(numbering.index(ofNumber: 1) == 2)
    }

    @Test func givenByTheReader() async {
        await keepingDefaults(["pageNumberOffsets"]) {
            let (numbering, document) = numbering(12) { _ in nil }
            numbering.useStored(for: "test:alt")
            numbering.setNumber(1, ofPage: 3)
            #expect(numbering.isManual)
            #expect(document.page(at: 5)?.label == "3")
            #expect(numbering.index(ofNumber: 3) == 5)

            // Kept for the document, and for its next version.
            let again = self.numbering(12) { _ in nil }.0
            PageNumbering.carryOver(from: "test:alt", to: "test:neu")
            again.useStored(for: "test:neu")
            #expect(again.offset == 3)

            numbering.setNumber(nil, ofPage: 3)
            #expect(!numbering.isManual)
            #expect(numbering.labels[5] == "6")
            #expect(UserDefaults.standard.dictionary(forKey: "pageNumberOffsets")?["test:alt"] == nil)
        }
    }

    @Test func referencesFollowTheReadersNumber() async {
        await keepingDefaults(["pageNumberOffsets"]) {
            var pdf = TestPDF(texts: ["Siehe Seite 5."] + Array(repeating: "Text", count: 8))
            pdf.printedNumber = { _ in nil }
            let document = pdf.document()
            @MainActor func targets() -> [PageReferences.Reference.Target] {
                PageReferences(document: document, name: nil).references(on: document.page(at: 0)!).map(\.target)
            }
            // Nothing says which page is page 5 until the reader does.
            #expect(targets().isEmpty)
            PageNumbering.of(document).setNumber(2, ofPage: 3)
            #expect(targets() == [.page(6)])
        }
    }

    @Test func bothHalvesShareTheNumbers() {
        let document = TestPDF(texts: ["Eins", "Zwei"]).document()
        #expect(ViewerModel(document: document, fileURL: nil).numbering === ViewerModel(document: document, fileURL: nil).numbering)
    }
}
