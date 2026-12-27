import DisplayList
import Foundation
import Raster
import RenderPage
import Testing

/// A local file named `.xht` or `.xhtml` is read as XHTML, by the XML parser, as a browser reads
/// a `file:` URL by its extension: its `CDATA` style sheet applies and its self-closing `div`s
/// are siblings, one green box above one blue box.
struct XHTMLFileTests {
  @Test func xhtFileIsParsedAsXML() async throws {
    let input = RenderOptions.Input.html(ReferenceImage.fixtures.appending(path: "xhtml/page.xht"))
    let png = try await PagePipeline(viewport: Size(width: 400, height: 300)).png(of: input)
    let bitmap = try ReferenceImage.bitmap(png: png, scale: 1)

    #expect(bitmap.pixel(column: 50, row: 50) == Pixel(red: 0, green: 128, blue: 0))
    #expect(bitmap.pixel(column: 50, row: 150) == Pixel(red: 0, green: 0, blue: 255))
  }
}
