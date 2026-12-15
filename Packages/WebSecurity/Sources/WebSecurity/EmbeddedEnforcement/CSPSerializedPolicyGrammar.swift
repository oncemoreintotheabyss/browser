/// CSP's `serialized-policy` grammar (section 2.2), for values that are sent as a header.
///
/// https://w3c.github.io/webappsec-csp/#grammardef-serialized-policy
enum CSPSerializedPolicyGrammar {
  /// Whether `value` is directives separated by semicolons, each a name of letters, digits,
  /// and `-`, and a value of visible ASCII other than `,` and `;`. Only spaces and tabs may
  /// separate tokens: the value is reflected in the `Sec-Required-CSP` header, and a header
  /// value holds no CR or LF.
  static func isSerializedPolicy(_ value: String) -> Bool {
    let segments = value.split(separator: ";", omittingEmptySubsequences: false)
    for (index, segment) in segments.enumerated() {
      let words = segment.split(whereSeparator: { $0 == " " || $0 == "\t" })
      if words.isEmpty, index > 0, segment.allSatisfy({ $0 == " " || $0 == "\t" }) { continue }
      guard let name = words.first, isDirectiveName(name),
        words.dropFirst().allSatisfy(isDirectiveValueToken)
      else { return false }
    }
    return true
  }

  private static func isDirectiveName(_ name: Substring) -> Bool {
    name.unicodeScalars.allSatisfy { ASCII.isAlpha($0) || ASCII.isDigit($0) || $0 == "-" }
  }

  private static func isDirectiveValueToken(_ token: Substring) -> Bool {
    token.unicodeScalars.allSatisfy { scalar in
      (0x21...0x7E).contains(scalar.value) && scalar != "," && scalar != ";"
    }
  }
}
