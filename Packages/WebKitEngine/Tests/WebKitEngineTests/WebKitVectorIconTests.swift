import EngineInterface
import Foundation
import Testing
import WebKitEngine

/// An SVG icon, drawn by WebKit into a bitmap the app can decode.
@MainActor
struct WebKitVectorIconTests {
  let page: any Page = WebKitEngine().makePage()

  @Test
  func `a vector icon comes first, as a PNG drawn at the preferred size`() async throws {
    page.load(Fixture.vectorIcon.url)
    try await wait { page.icon != nil }

    let icon = try #require(page.icon)
    #expect(icon.url.absoluteString.hasPrefix("data:image/svg+xml"))
    #expect(icon.data.starts(with: [0x89, 0x50, 0x4E, 0x47]))
  }
}
