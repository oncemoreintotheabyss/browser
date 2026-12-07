/// The parameters of a `Content-Disposition` value, by lowercased name,
/// with quoted values unquoted. Enough for filenames: a `;` inside quotes
/// is kept.
struct DispositionParameters {
  private var values: [String: String] = [:]

  init(_ disposition: String) {
    for parameter in Self.split(disposition).dropFirst() {
      guard let equals = parameter.firstIndex(of: "=") else { continue }

      let name = parameter[..<equals].trimmingCharacters(in: .whitespaces).lowercased()
      var value = parameter[parameter.index(after: equals)...].trimmingCharacters(in: .whitespaces)
      if value.count >= 2, value.hasPrefix("\""), value.hasSuffix("\"") {
        value = String(value.dropFirst().dropLast()).replacing("\\\"", with: "\"")
      }
      values[name] = value
    }
  }

  subscript(name: String) -> String? {
    values[name]
  }

  /// Splits at each `;` that is not inside quotes.
  private static func split(_ text: String) -> [String] {
    var parts: [String] = []
    var current = ""
    var isQuoted = false
    for character in text {
      if character == "\"" { isQuoted.toggle() }
      if character == ";", !isQuoted {
        parts.append(current)
        current = ""
      } else {
        current.append(character)
      }
    }
    parts.append(current)
    return parts
  }
}
