import DisplayList
import Fetch
import StyleOutput
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// A page's `object` elements whose `data` is an image show it as an `img`
/// would; any other `object` keeps its fallback content.
@Suite struct ObjectImageTests {
  private func rendered(_ page: String) async throws -> RenderedPage {
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport())
    )
    let document = await preparation.prepareFully(try await FixtureTransport.document(page))
    return RenderedPage(
      document: document.loaded,
      authorStylesheets: document.stylesheets,
      images: document.images,
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
  }

  private func imageDraws(in page: RenderedPage) -> [Rectangle] {
    page.displayList.commands.compactMap { command in
      guard case .drawImage(_, _, let destination) = command else { return nil }
      return destination
    }
  }

  private func replacedContents(in page: RenderedPage) -> [ReplacedContent] {
    let tree = page.styledDocument.tree
    return (0..<tree.count).map(StyledNodeID.init(index:)).compactMap(tree.replacedContent(of:))
  }

  @Test func objectWhoseDataIsAnImageShowsIt() async throws {
    let page = try await rendered("object-image.html")

    #expect(page.images.count == 1)
    #expect(replacedContents(in: page).map(\.image) == [1])
    #expect(imageDraws(in: page).map(\.size) == [Size(width: 4, height: 2)])
  }

  @Test func objectWhoseDataIsNotAnImageShowsItsFallbackContent() async throws {
    let page = try await rendered("object-fallback.html")

    #expect(page.images.isEmpty)
    #expect(replacedContents(in: page).isEmpty)
    #expect(imageDraws(in: page).isEmpty)
  }

  @Test func objectRequestIsANavigationRequestWithCredentials() {
    let document = WebURL("https://example.test/page.html")!
    let data = WebURL("https://elsewhere.test/a.png")!
    let request = ImageSource(url: data, element: .object).request(for: document)

    #expect(request.url == data)
    #expect(request.destination == .object)
    #expect(request.mode == .navigate)
    #expect(request.credentialsMode == .include)
    #expect(request.referrer == .url(document))
  }
}
