import DisplayList
import Foundation
import RenderPage
import StyleOutput
import Testing

/// Background images are read from the files a page's styles name, each
/// relative to the stylesheet that names it.
@Suite struct BackgroundImageTests {
  @Test func backgroundImagesAreReadRelativeToTheirStylesheets() async throws {
    let file = ReferenceImage.fixtures.appending(path: "backgrounds/page.html")
    let page = try await PagePipeline(viewport: Size(width: 400, height: 300))
      .styledPage(ofHTMLFile: file)
    let linked = file.deletingLastPathComponent().appending(path: "styles/linked.css")
    let loaded = [
      ImageReference(url: "colors-4x2.png"),
      ImageReference(url: "tile.png", baseURL: linked.absoluteString),
      ImageReference(url: "missing.png"),
    ]

    #expect(page.tree.imageReferences == loaded)
    #expect(loaded.map { page.tree.image(for: $0)?.image } == [1, 2, nil])
    #expect(page.images.count == 2)
  }
}
