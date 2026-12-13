/// Escapes fixed text for the two languages a part list is written in.
struct PatternEscaper: Sendable {
  /// https://urlpattern.spec.whatwg.org/#escape-a-regexp-string
  func regexp(_ input: String) -> String {
    escape(input, specials: ".+*?^${}()[]|/\\")
  }

  /// https://urlpattern.spec.whatwg.org/#escape-a-pattern-string
  func patternString(_ input: String) -> String {
    escape(input, specials: "+*?:{}()\\")
  }

  private func escape(_ input: String, specials: String) -> String {
    var result = ""
    for scalar in input.unicodeScalars {
      if specials.unicodeScalars.contains(scalar) {
        result += "\\"
      }
      result.unicodeScalars.append(scalar)
    }
    return result
  }
}
