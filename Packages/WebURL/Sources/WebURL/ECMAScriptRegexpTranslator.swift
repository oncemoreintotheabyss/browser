/// Rewrites the parts of an ECMAScript regular expression (with the `v`
/// flag) that ICU reads differently, so that ICU matches what JavaScript
/// would.
///
/// - `[^]` matches any code point in ECMAScript and is unterminated in ICU;
///   it becomes `[\s\S]`. A segment wildcard with no delimiter is `[^]+?`.
/// - `[]` matches nothing in ECMAScript and is unterminated in ICU; it
///   becomes `(?!)`.
/// - An escaped letter that is not one of ECMAScript's escapes is an error
///   with the `v` flag, where ICU gives many of them a meaning (`\H`, `\m`).
///
/// Other differences are left to ICU and recorded as expected failures.
struct ECMAScriptRegexpTranslator: Sendable {
  /// The letters ECMAScript's `v` flag allows after a backslash.
  private static let escapeLetters: Set<Unicode.Scalar> = [
    "B", "D", "P", "S", "W", "b", "c", "d", "f", "k", "n", "p", "r", "s", "t", "u", "v", "w", "x",
  ]

  func icuPattern(from source: String) throws(URLPatternError) -> String {
    let scalars = Array(source.unicodeScalars)
    var result = String.UnicodeScalarView()
    var isInsideClass = false
    var index = 0
    while index < scalars.count {
      let scalar = scalars[index]
      if scalar == "\\" {
        guard index + 1 < scalars.count else {
          throw URLPatternError("The regular expression \(source) ends in a backslash.")
        }
        let escaped = scalars[index + 1]
        if escaped.isASCIIAlpha, !Self.escapeLetters.contains(escaped) {
          throw URLPatternError("The regular expression \(source) has an unknown escape.")
        }
        result.append(contentsOf: [scalar, escaped])
        index += 2
        continue
      }
      if !isInsideClass, scalar == "[" {
        let (replacement, length) = Self.emptyClass(in: scalars, at: index)
        if let replacement {
          result.append(contentsOf: replacement.unicodeScalars)
          index += length
          continue
        }
        isInsideClass = true
      } else if isInsideClass, scalar == "]" {
        isInsideClass = false
      }
      result.append(scalar)
      index += 1
    }
    return String(result)
  }

  /// The ICU form of `[]` or `[^]` at `index`, with its length in code
  /// points, or nil for any other class.
  private static func emptyClass(
    in scalars: [Unicode.Scalar], at index: Int
  ) -> (replacement: String?, length: Int) {
    let next = scalars[(index + 1)...].prefix(2)
    if next.first == "]" {
      return ("(?!)", 2)
    }
    if Array(next) == ["^", "]"] {
      return ("[\\s\\S]", 3)
    }
    return (nil, 0)
  }
}
