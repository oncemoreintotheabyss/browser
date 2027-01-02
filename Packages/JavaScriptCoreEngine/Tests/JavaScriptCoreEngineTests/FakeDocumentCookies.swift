import DOM
import ScriptEngineInterface

/// The page's cookies as `document.cookie` sees them in these tests: it keeps each cookie
/// string it receives, with the URL and the origins it came for, and reads back the name-value pair of each,
/// whatever the URL.
@MainActor
final class FakeDocumentCookies: DocumentCookieAccess {
  private(set) var received: [String] = []
  private(set) var urls: [String] = []
  private(set) var origins: [[DocumentOrigin]] = []

  func cookieString(for url: String, origins: [DocumentOrigin]) -> String {
    urls.append(url)
    self.origins.append(origins)
    return received.map { $0.split(separator: ";")[0] }.joined(separator: "; ")
  }

  func receive(cookieString: String, for url: String, origins: [DocumentOrigin]) {
    urls.append(url)
    self.origins.append(origins)
    received.append(cookieString)
  }
}
