import JSRegExp

/// A component's regular expression: an ECMAScript `RegExp` with the `v`
/// flag, and `i` when the pattern ignores case, as the standard makes it.
///
/// The initializer parses and compiles the expression once, so an invalid
/// expression throws up front, as the standard does.
struct PatternRegexpMatcher: Sendable, Hashable {
  /// The expression in ECMAScript syntax.
  let source: String
  let ignoresCase: Bool
  /// The most steps one match may take: patterns come from pages, so a
  /// nested repetition must not hang the thread. Reaching it is no match,
  /// as in JavaScriptCore.
  let stepLimit: Int
  private let matcher: JSRegExpMatcher

  init(
    source: String,
    ignoresCase: Bool,
    stepLimit: Int = JSRegExpMatcher.defaultStepLimit
  ) throws(URLPatternError) {
    self.source = source
    self.ignoresCase = ignoresCase
    self.stepLimit = stepLimit
    let flags: JSRegExpFlags = ignoresCase ? [.unicodeSets, .ignoreCase] : [.unicodeSets]
    do {
      let pattern = try JSRegExpPattern(source: Array(source.utf16), flags: flags)
      matcher = JSRegExpMatcher(pattern: pattern)
    } catch {
      throw URLPatternError("The regular expression \(source) is not valid: \(error.message).")
    }
  }

  /// The standard's `RegExpBuiltinExec` from the start of `input`: the
  /// values of the capturing groups, nil for a group that took no part in
  /// the match, or nil when the expression does not match or reaches the
  /// step limit.
  func exec(_ input: String) -> [String?]? {
    let text = Array(input.utf16)
    guard let match = try? matcher.exec(text, lastIndex: 0, stepLimit: stepLimit) else {
      return nil
    }
    return match.captures.dropFirst().map { range in
      range.map { String(decoding: text[$0], as: UTF16.self) }
    }
  }

  static func == (left: Self, right: Self) -> Bool {
    left.source == right.source && left.ignoresCase == right.ignoresCase
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(source)
    hasher.combine(ignoresCase)
  }
}
