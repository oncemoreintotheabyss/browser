import Foundation
import ScriptEngineInterface

/// A stand-in for the page's Fetch header rules, enough to test the bindings: names are
/// letters and hyphens, values have no line breaks, `Cookie` is a forbidden request header,
/// `Set-Cookie` a forbidden response header name, and `Accept` the one no-CORS-safelisted
/// name. Fetch's own rules are tested where Fetch runs the web-platform-tests through these
/// bindings.
struct FakeHeaderRules: FetchHeaderRules {
  func isName(_ name: String) -> Bool {
    !name.isEmpty && name.allSatisfy { $0.isLetter || $0 == "-" }
  }

  func isValue(_ value: String) -> Bool {
    !value.contains("\n") && value == normalize(value)
  }

  func normalize(_ value: String) -> String {
    value.trimmingCharacters(in: .whitespaces)
  }

  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool {
    header.name.lowercased() == "cookie"
  }

  func isForbiddenResponseHeaderName(_ name: String) -> Bool {
    name.lowercased() == "set-cookie"
  }

  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool {
    isNoCORSSafelistedRequestHeaderName(header.name)
  }

  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool {
    name.lowercased() == "accept"
  }

  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool {
    name.lowercased() == "range"
  }

  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? {
    let values = headers.filter { $0.name.lowercased() == name.lowercased() }.map(\.value)
    return values.isEmpty ? nil : values.joined(separator: ", ")
  }

  func extractedLength(from headers: [HeaderEntry]) -> Int? {
    combinedValue(of: "content-length", in: headers).flatMap { Int($0) }
  }

  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] {
    Set(headers.map { $0.name.lowercased() }).sorted().compactMap { name in
      combinedValue(of: name, in: headers).map { HeaderEntry(name: name, value: $0) }
    }
  }
}
