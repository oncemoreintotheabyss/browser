import ScriptEngineInterface

/// The page's cookies as `document.cookie` sees them in these tests: it keeps each cookie
/// string it receives, with the URL it came for, and reads back the name-value pair of each,
/// whatever the URL.
@MainActor
final class FakeDocumentCookies: DocumentCookieAccess {
  private(set) var received: [String] = []
  private(set) var urls: [String] = []

  func cookieString(for url: String) -> String {
    urls.append(url)
    return received.map { $0.split(separator: ";")[0] }.joined(separator: "; ")
  }

  func receive(cookieString: String, for url: String) {
    urls.append(url)
    received.append(cookieString)
  }
}
