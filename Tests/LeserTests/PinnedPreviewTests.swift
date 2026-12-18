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

/// Link previews pinned in a window of their own.
@MainActor
@Suite(.serialized)
struct PinnedPreviewTests {
    @Test func showsThePlaceAndClosesWithItsWindow() throws {
        let document = TestPDF(texts: ["Eins", "Zwei", "Drei"]).document()
        let owner = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200),
                             styleMask: [.titled, .closable], backing: .buffered, defer: true)
        owner.isReleasedWhenClosed = false
        let page = try #require(document.page(at: 2))
        let preview = try #require(PinnedPreview.open(PDFDestination(page: page, at: CGPoint(x: 0, y: 100)),
                                                      documentTitle: nil, owner: owner))
        #expect(preview.panel.isVisible)
        #expect(preview.panel.title == Bookmark.pageName("3"))
        owner.close()
        #expect(!preview.panel.isVisible)
    }

    @Test func titleOfAnotherDocument() throws {
        let document = TestPDF(texts: ["Eins", "Zwei"]).document()
        let page = try #require(document.page(at: 1))
        let preview = try #require(PinnedPreview.open(PDFDestination(page: page, at: .zero),
                                                      documentTitle: "Atlas der Sterne", owner: nil))
        #expect(preview.panel.title == "Atlas der Sterne – " + Bookmark.pageName("2"))
        preview.panel.close()
    }

    @Test func placeOfALink() throws {
        let model = ViewerModel(document: TestPDF(texts: ["Eins", "Zwei"]).document(), fileURL: nil)
        let preview = LinkPreview(view: model.pdfView)
        #expect(preview.place(of: .page(1, point: nil))?.destination.page === model.document.page(at: 1))
        #expect(preview.place(of: .page(1, point: CGPoint(x: 0, y: 50)))?.destination.point.y == 50)
        #expect(preview.place(of: .page(7, point: nil)) == nil)
    }
}
