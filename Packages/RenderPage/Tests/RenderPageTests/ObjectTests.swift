import DisplayList
import Foundation
import RenderPage
import StyleOutput
import Testing

/// `object` elements whose `data` is a local image show it, as an `img`
/// does; any other `object` keeps its fallback content.
@Suite struct ObjectTests {
  private let pipeline = PagePipeline(viewport: Size(width: 400, height: 300))

  @Test func objectShowsItsImageNumberedWithTheImgOfTheSameFile() async throws {
    let page = try await pipeline.styledPage(
      ofHTMLFile: ReferenceImage.fixtures.appending(path: "objects/image.html"))
    let colors = ReplacedContent(
      image: 1, naturalWidth: 4, naturalHeight: 2, pixelWidth: 4, pixelHeight: 2)

    #expect(replacedContents(of: page) == [colors, colors])
    #expect(page.images.count == 1)
  }

  @Test func objectWhoseDataIsNotAnImageShowsItsFallbackContent() async throws {
    let page = try await pipeline.styledPage(
      ofHTMLFile: ReferenceImage.fixtures.appending(path: "objects/not-an-image.html"))

    #expect(replacedContents(of: page).isEmpty)
    #expect(page.images.isEmpty)
  }

  private func replacedContents(of page: StyledPage) -> [ReplacedContent] {
    (0..<page.tree.count).map(StyledNodeID.init(index:))
      .compactMap { page.tree.replacedContent(of: $0) }
  }
}
