import Foundation
import Testing

@testable import WebKitEngine

/// Turning a document's resolved `href` into a URL without encoding twice.
struct IconHrefTests {
  @Test
  func `escapes already in a data URL are kept as they are`() {
    let url = WebKitIconLoader.url(fromHref: "data:image/svg+xml,%3Csvg xmlns='x'%3E")

    #expect(url?.absoluteString == "data:image/svg+xml,%3Csvg%20xmlns='x'%3E")
  }
}
