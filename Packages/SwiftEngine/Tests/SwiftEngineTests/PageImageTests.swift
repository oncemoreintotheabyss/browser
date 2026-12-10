import DisplayList
import Fetch
import StyleOutput
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// A page's `img` elements: fetched and decoded before the page is shown,
/// drawn by Paint, and handed to Raster.
@Suite struct PageImageTests {
  private let colors = ReplacedContent(
    image: 1, naturalWidth: 4, naturalHeight: 2, pixelWidth: 4, pixelHeight: 2)

  private func prepared() async throws -> PreparedDocument {
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport())
    )
    return await preparation.prepareFully(try await FixtureTransport.document("images.html"))
  }

  @Test func fetchesEachImageOnceAndLeavesOutWhatDoesNotDecode() async throws {
    let images = try await prepared().images

    #expect(images.decoded.count == 1)
    #expect(images.decoded[ImageIdentifier(rawValue: 1)]?.width == 4)
    #expect(images.contents.values.sorted { $0.image ?? 0 < $1.image ?? 0 } == [colors, colors])
  }

  @Test func rendersImagesAtTheirSizesAndDrawsThem() async throws {
    let document = try await prepared()
    let rendered = RenderedPage(
      document: document.loaded,
      authorStylesheets: document.stylesheets,
      images: document.images,
      viewport: Size(width: 800, height: 600),
      scale: 1,
      textMeasurer: FixedWidthTextMeasurer()
    )
    let draws = rendered.displayList.commands.compactMap { command -> Rectangle? in
      guard case .drawImage(_, _, let destination) = command else { return nil }
      return destination
    }

    #expect(rendered.images.count == 1)
    #expect(draws.map(\.size) == [Size(width: 40, height: 20), Size(width: 4, height: 2)])
  }

  @Test func imageRequestIsANoCORSImageRequestWithCredentials() {
    let document = WebURL("https://example.test/page.html")!
    let image = WebURL("https://elsewhere.test/a.png")!
    let request = Request.image(at: image, for: document)

    #expect(request.url == image)
    #expect(request.destination == .image)
    #expect(request.mode == .noCORS)
    #expect(request.credentialsMode == .include)
    #expect(request.referrer == .url(document))
  }
}
