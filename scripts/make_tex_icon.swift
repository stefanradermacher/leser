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

// Draws the TeX logo for the LaTeX tab of the settings, as a vector image. Leser and Bleistift
// use the same file. Needs TeX Live for the typeface, Computer Modern in its OpenType version.
//
//   swift scripts/make_tex_icon.swift "$(kpsewhich lmroman10-regular.otf)" Resources/Assets.xcassets/TeX.imageset/TeX.pdf

import AppKit

let arguments = CommandLine.arguments
guard arguments.count == 3,
      let descriptors = CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: arguments[1]) as CFURL) as? [CTFontDescriptor],
      let descriptor = descriptors.first
else { fatalError("make_tex_icon.swift FONT OUTPUT") }

let em = 100.0
let font = CTFontCreateWithFontDescriptor(descriptor, em, nil)
let logo = CGMutablePath()
var x = 0.0
// As TeX itself defines it: T\kern-.1667em \lower.5ex\hbox{E}\kern-.125em X
for (letter, kern, drop) in [("T", 0.1667, 0.0), ("E", 0.125, 0.5), ("X", 0, 0)] {
    var characters = Array(letter.utf16), glyphs: [CGGlyph] = [0]
    CTFontGetGlyphsForCharacters(font, &characters, &glyphs, 1)
    logo.addPath(CTFontCreatePathForGlyph(font, glyphs[0], nil)!,
                 transform: CGAffineTransform(translationX: x, y: -drop * CTFontGetXHeight(font)))
    x += CTFontGetAdvancesForGlyphs(font, .horizontal, glyphs, nil, 1) - kern * em
}

// The size of the system's symbols in a toolbar; the strokes a little heavier to match them.
var page = CGRect(x: 0, y: 0, width: 30, height: 22)
let stroke = 3.0
let bounds = logo.boundingBoxOfPath.insetBy(dx: -stroke / 2, dy: -stroke / 2)
let scale = (page.width - 1) / bounds.width
let context = CGContext(URL(fileURLWithPath: arguments[2]) as CFURL, mediaBox: &page, nil)!
context.beginPDFPage(nil)
context.translateBy(x: page.midX, y: page.midY)
context.scaleBy(x: scale, y: scale)
context.translateBy(x: -bounds.midX, y: -bounds.midY)
context.addPath(logo)
context.setLineWidth(stroke)
context.setLineJoin(.round)
context.drawPath(using: .fillStroke)
context.endPDFPage()
context.closePDF()
