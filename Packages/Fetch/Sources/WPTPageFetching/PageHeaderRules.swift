import Fetch
import ScriptEngineInterface

/// Fetch's header rules as a page's `Headers` class asks for them: `Header` and `HeaderList`,
/// behind `ScriptEngineInterface`'s seam. The engine (SwiftEngine) gives its pages the same;
/// here it lets web-platform-tests that use the fetch() classes run through `WPTTestharness`
/// without Fetch depending on an engine.
public struct PageHeaderRules: FetchHeaderRules {
  public init() {}

  public func isName(_ name: String) -> Bool { Header.isName(name) }

  public func isValue(_ value: String) -> Bool { Header.isValue(value) }

  public func normalize(_ value: String) -> String { Header.normalize(value) }

  public func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool {
    Header(name: header.name, value: header.value).isForbiddenRequestHeader
  }

  public func isForbiddenResponseHeaderName(_ name: String) -> Bool {
    Header.isForbiddenResponseName(name)
  }

  public func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool {
    Header(name: header.name, value: header.value).isNoCORSSafelistedRequestHeader
  }

  /// "No-CORS-safelisted request-header name": the names `isNoCORSSafelistedRequestHeader`
  /// allows.
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header-name
  public func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool {
    let names = ["accept", "accept-language", "content-language", "content-type"]
    return names.contains(name.lowercased())
  }

  public func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool {
    Header.isPrivilegedNoCORSName(name)
  }

  public func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? {
    list(headers).get(name)
  }

  public func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] {
    list(headers).sortedAndCombined().map { HeaderEntry(name: $0.name, value: $0.value) }
  }

  public func extractedLength(from headers: [HeaderEntry]) -> Int? {
    list(headers).extractedLength
  }

  private func list(_ headers: [HeaderEntry]) -> HeaderList {
    HeaderList(headers.map { Header(name: $0.name, value: $0.value) })
  }
}
