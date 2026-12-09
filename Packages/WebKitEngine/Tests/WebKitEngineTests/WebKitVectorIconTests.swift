import EngineInterface
import Foundation
import Testing
import WebKit
import WebKitEngine

/// An SVG icon, drawn by WebKit into a bitmap the app can decode.
@MainActor
struct WebKitVectorIconTests {
  let page: any Page = WebKitEngine().makePage()

  @Test
  func `a vector icon comes first, as a PNG drawn at the preferred size`() async throws {
    let canvasWorks = await canvasEncodingWorks()
    page.load(Fixture.vectorIcon.url)
    try await wait { page.icon != nil }

    let icon = try #require(page.icon)
    withKnownIssue("This machine's WebKit cannot read a canvas back, so the next icon is used") {
      #expect(icon.url.absoluteString.hasPrefix("data:image/svg+xml"))
    } when: {
      !canvasWorks
    }
    #expect(icon.data.starts(with: [0x89, 0x50, 0x4E, 0x47]))
  }

  private func canvasEncodingWorks() async -> Bool {
    let probe = WebPage()
    probe.load(Fixture.first.url)
    try? await wait { !probe.isLoading && probe.url != nil }
    return await CanvasEncoding.works(in: probe)
  }
}
