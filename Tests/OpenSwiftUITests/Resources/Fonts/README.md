# Test fonts

## tiny-test.ttf

A 388-byte TrueType font with a handful of glyphs (`cmap`, `glyf`, `head`, `hhea`, `hmtx`, `loca`, `maxp` only).
It was hand-built for the OpenCoreGraphics test suite (`Tests/OpenCoreGraphicsTests/Resources/tiny-test.ttf`,
added in the commit "feat: US-060 - CGFont carrega fonte TrueType e mede glifos") by the OpenSwiftUI/OpenCoreGraphics maintainer.
It contains no third-party glyph data and has no `name` table or copyright string, so it is covered by this repository's
MIT license (see `LICENSE` at the project root) and can be redistributed with the tests.
