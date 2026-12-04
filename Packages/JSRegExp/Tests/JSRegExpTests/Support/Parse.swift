@testable import JSRegExp

/// Parses `pattern` with the flags written as source text, as a regular expression literal would.
func parse(_ pattern: String, _ flags: String = "") throws -> JSRegExpPattern {
  try JSRegExpPattern(source: pattern.utf16, flags: JSRegExpFlags(source: flags.utf16))
}

/// The root of `pattern` parsed with `flags`.
func root(_ pattern: String, _ flags: String = "") throws -> JSRegExpNode {
  try parse(pattern, flags).root
}

/// A character node for a one-scalar string.
func character(_ text: Unicode.Scalar) -> JSRegExpNode {
  .character(text.value)
}
