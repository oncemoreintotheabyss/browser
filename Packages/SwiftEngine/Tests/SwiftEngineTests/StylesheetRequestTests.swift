import Fetch
import Testing
import WebURL

@testable import SwiftEngine

/// The request a page makes for a stylesheet, as HTML's `link` element
/// makes it.
@Suite struct StylesheetRequestTests {
  private let document = WebURL("https://example.test/folder/page.html")!
  private let stylesheet = WebURL("https://elsewhere.test/style.css")!

  @Test func isANoCORSStyleRequestWithCredentials() {
    let request = Request.stylesheet(at: stylesheet, for: document)
    #expect(request.url == stylesheet)
    #expect(request.destination == .style)
    #expect(request.mode == .noCORS)
    #expect(request.credentialsMode == .include)
  }

  @Test func theDocumentIsTheReferrerUnderTheDefaultPolicy() {
    let request = Request.stylesheet(at: stylesheet, for: document)
    #expect(request.referrer == .url(document))
    #expect(request.referrerPolicy == .none)
    guard case .origin(let origin) = request.origin,
      case .tuple(let scheme, let host, _) = origin
    else {
      Issue.record("The request's origin is not the document's")
      return
    }
    #expect(scheme == "https" && host.serialized == "example.test")
  }
}
