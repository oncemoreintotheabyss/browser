import DOM
import ScriptEngineInterface

/// The page's cookies as `document.cookie` sees them in these tests: it keeps the name-value
/// pair of each cookie string it receives, whatever the URL, and reads them back joined.
@MainActor
final class KeptDocumentCookies: DocumentCookieAccess {
  private var pairs: [String] = []

  func cookieString(for url: String, origins: [DocumentOrigin]) -> String {
    pairs.joined(separator: "; ")
  }

  func receive(cookieString: String, for url: String, origins: [DocumentOrigin]) {
    pairs.append(String(cookieString.split(separator: ";")[0]))
  }
}
