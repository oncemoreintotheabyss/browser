import ScriptEngineInterface

/// Header rules that let every header through, enough for the cookiestore pages' `Headers`
/// and `fetch()` to carry a `Content-Type` to the test server and read one back. Fetch's real
/// rules cannot be used here: Fetch depends on this package.
struct PageHeaderRules: FetchHeaderRules {
  func isName(_ name: String) -> Bool {
    !name.isEmpty && name.unicodeScalars.allSatisfy { $0.value > 0x20 && $0.value < 0x7F }
  }

  func isValue(_ value: String) -> Bool {
    !value.unicodeScalars.contains { $0 == "\0" || $0 == "\r" || $0 == "\n" }
  }

  func normalize(_ value: String) -> String {
    let isWhitespace = { (character: Character) in " \t\r\n".contains(character) }
    return String(value.drop(while: isWhitespace).reversed().drop(while: isWhitespace).reversed())
  }

  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool { false }
  func isForbiddenResponseHeaderName(_ name: String) -> Bool { false }
  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool { true }
  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool { true }
  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool { false }

  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String? {
    let values = headers.filter { $0.name.lowercased() == name.lowercased() }.map(\.value)
    return values.isEmpty ? nil : values.joined(separator: ", ")
  }

  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry] {
    let names = Set(headers.map { $0.name.lowercased() }).sorted()
    return names.compactMap { name in
      combinedValue(of: name, in: headers).map { HeaderEntry(name: name, value: $0) }
    }
  }
}
