import Fetch
import ScriptEngineInterface

/// Fetch's header rules as a page's `Headers`, `Request`, and `Response` classes ask for them:
/// `Header` and `HeaderList`, behind `ScriptEngineInterface`'s seam. A copy of Fetch's
/// test helper of that name, for `urlencoded-parser.any.js`'s `formData()` subtests.
struct PageHeaderRules: FetchHeaderRules {
  func isName(_ name: String) -> Bool { Header.isName(name) }

  func isValue(_ value: String) -> Bool { Header.isValue(value) }

  func normalize(_ value: String) -> String { Header.normalize(value) }

  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool {
    Header(name: header.name, value: header.value).isForbiddenRequestHeader
  }

  func isForbiddenResponseHeaderName(_ name: String) -> Bool {
    Header.isForbiddenResponseName(name)
  }

  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool {
    Header(name: header.name, value: header.value).isNoCORSSafelistedRequestHeader
  }

  /// "No-CORS-safelisted request-header name": the names `isNoCORSSafelistedRequestHeader`
  /// allows.
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header-name
  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool {
    let names = ["accept", "accept-language", "content-language", "content-type"]
    return names.contains(name.lowercased())
  }

  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool {
    Header.isPrivilegedNoCORSName(name)
  }

  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? {
    list(headers).get(name)
  }

  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] {
    list(headers).sortedAndCombined().map { HeaderEntry(name: $0.name, value: $0.value) }
  }

  private func list(_ headers: [HeaderEntry]) -> HeaderList {
    HeaderList(headers.map { Header(name: $0.name, value: $0.value) })
  }
}
