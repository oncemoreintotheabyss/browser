import ICU

/// A component's regular expression, run by the system ICU where the
/// standard runs an ECMAScript `RegExp` with the `v` flag.
///
/// It keeps the source, not a compiled ICU object, so it stays a `Sendable`
/// value; each match compiles the expression again. The initializer compiles
/// it once to report an invalid expression up front, as the standard does.
struct PatternRegexpMatcher: Sendable, Hashable {
  /// The expression in ECMAScript syntax.
  let source: String
  /// The same expression in ICU's syntax.
  let icuSource: String
  let ignoresCase: Bool

  init(source: String, ignoresCase: Bool) throws(URLPatternError) {
    self.source = source
    icuSource = try ECMAScriptRegexpTranslator().icuPattern(from: source)
    self.ignoresCase = ignoresCase
    guard withRegularExpression({ _ in true }) == true else {
      throw URLPatternError("The regular expression \(source) is not valid.")
    }
  }

  /// The standard's `RegExpBuiltinExec` from the start of `input`: the
  /// values of the capturing groups, nil for a group that took no part in
  /// the match, or nil when the expression does not match.
  func exec(_ input: String) -> [String?]? {
    let text = Array(input.utf16)
    return withRegularExpression { regularExpression in
      text.withUnsafeBufferPointer { buffer in
        captures(of: regularExpression, in: buffer)
      }
    } ?? nil
  }

  private func captures(
    of regularExpression: OpaquePointer, in text: UnsafeBufferPointer<UInt16>
  ) -> [String?]? {
    var status = U_ZERO_ERROR
    uregex_setText(regularExpression, text.baseAddress, Int32(text.count), &status)
    guard uregex_find(regularExpression, 0, &status) != 0, status.rawValue <= 0 else {
      return nil
    }
    let groupCount = uregex_groupCount(regularExpression, &status)
    guard status.rawValue <= 0 else { return nil }
    var values: [String?] = []
    for group in stride(from: Int32(1), through: groupCount, by: 1) {
      let start = uregex_start(regularExpression, group, &status)
      let end = uregex_end(regularExpression, group, &status)
      guard status.rawValue <= 0 else { return nil }
      guard start >= 0, end >= start else {
        values.append(nil)
        continue
      }
      values.append(String(decoding: text[Int(start)..<Int(end)], as: UTF16.self))
    }
    return values
  }

  /// Compiles the expression and passes it to `body`; nil when ICU rejects
  /// the expression.
  private func withRegularExpression<Result>(
    _ body: (OpaquePointer) -> Result
  ) -> Result? {
    let pattern = Array(icuSource.utf16)
    let flags = ignoresCase ? UInt32(UREGEX_CASE_INSENSITIVE.rawValue) : 0
    var status = U_ZERO_ERROR
    let regularExpression = uregex_open(pattern, Int32(pattern.count), flags, nil, &status)
    guard status.rawValue <= U_ZERO_ERROR.rawValue, let regularExpression else { return nil }
    defer { uregex_close(regularExpression) }
    return body(regularExpression)
  }
}
