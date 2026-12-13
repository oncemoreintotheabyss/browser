@testable import Fetch

/// The `headers` member of a `ResponseInit`, as `new Response(body, init)` reads it: each
/// header appended to a `Headers` whose guard is "response".
///
/// https://fetch.spec.whatwg.org/#dom-response
enum WPTResponseInit {
  /// The header list the constructor makes, or `nil` where it throws a `TypeError`.
  static func headerList(_ headers: [(name: String, value: String)]) -> HeaderList? {
    var headerList = HeaderList()
    for header in headers {
      let value = Header.normalize(header.value)
      guard Header.isName(header.name), Header.isValue(value) else { return nil }
      if Header.isForbiddenResponseName(header.name) { continue }
      headerList.append(name: header.name, value: value)
    }
    return headerList
  }
}
