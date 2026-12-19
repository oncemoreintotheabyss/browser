import Infra

/// What "extract header list values" gives: null, failure, or the values.
///
/// https://fetch.spec.whatwg.org/#extract-header-list-values
public enum ExtractedHeaderValues: Sendable, Hashable {
  case absent
  case failure
  case values([String])
}

extension HeaderList {
  /// "Extract header list values" for a header whose ABNF is `#token` (a comma-separated list
  /// of tokens, empty elements skipped): `Access-Control-Expose-Headers`,
  /// `Access-Control-Allow-Methods`, and `Access-Control-Allow-Headers`. Every header named
  /// `name` adds its values; one that is not such a list is failure.
  ///
  /// https://fetch.spec.whatwg.org/#extract-header-list-values
  public func extractTokens(_ name: String) -> ExtractedHeaderValues {
    guard contains(name) else { return .absent }
    var values: [String] = []
    for header in headers where header.name.isASCIICaseInsensitiveMatch(name) {
      for element in header.value.split(separator: ",", omittingEmptySubsequences: false) {
        let token = element.trimmingHTTPWhitespace()
        if token.isEmpty { continue }
        guard Header.isName(token) else { return .failure }
        values.append(token)
      }
    }
    return .values(values)
  }
}

extension Substring {
  /// Without leading and trailing spaces and horizontal tabs (the OWS of a list).
  fileprivate func trimmingHTTPWhitespace() -> String {
    let isWhitespace: (Character) -> Bool = { $0 == " " || $0 == "\t" }
    return String(drop(while: isWhitespace).reversed().drop(while: isWhitespace).reversed())
  }
}
