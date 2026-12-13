import ScriptEngineInterface

/// Header rules that accept every header and forbid none: enough to show that the page's
/// rules reach its realm.
struct PermissiveHeaderRules: FetchHeaderRules {
  func isName(_ name: String) -> Bool { !name.isEmpty }
  func isValue(_ value: String) -> Bool { true }
  func normalize(_ value: String) -> String { value }
  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool { false }
  func isForbiddenResponseHeaderName(_ name: String) -> Bool { false }
  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool { true }
  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool { true }
  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool { false }

  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? {
    let values = headers.filter { $0.name == name }.map(\.value)
    return values.isEmpty ? nil : values.joined(separator: ", ")
  }

  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] { headers }
}
