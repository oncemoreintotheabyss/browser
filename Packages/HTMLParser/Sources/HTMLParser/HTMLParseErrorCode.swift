/// A parse error code of the WHATWG HTML specification, spelled exactly as the specification
/// spells it: `"eof-in-tag"`, `"duplicate-attribute"`, and so on
/// (https://html.spec.whatwg.org/multipage/parsing.html#parse-errors).
///
/// The tokenizer reports every code in the specification's table except two.
/// `surrogate-in-input-stream` cannot happen, because a Swift string never holds a lone
/// surrogate. Whether a self-closing start tag is a
/// `non-void-html-element-start-tag-with-trailing-solidus` is for tree construction to say.
public struct HTMLParseErrorCode: RawRepresentable, Hashable, Sendable {
  public var rawValue: String

  public init(rawValue: String) {
    self.rawValue = rawValue
  }
}

extension HTMLParseErrorCode: ExpressibleByStringLiteral {
  public init(stringLiteral value: String) {
    assert(Self.specificationCodes.contains(value), "\(value) is not a parse error code")
    rawValue = value
  }
}

extension HTMLParseErrorCode: CustomStringConvertible {
  public var description: String { rawValue }
}

extension HTMLParseErrorCode {
  /// Every code in the specification's table. A code written as a literal in this package is
  /// checked against it in debug builds, which catches a misspelled one.
  static let specificationCodes: Set<String> = [
    "abrupt-closing-of-empty-comment",
    "abrupt-doctype-public-identifier",
    "abrupt-doctype-system-identifier",
    "absence-of-digits-in-numeric-character-reference",
    "cdata-in-html-content",
    "character-reference-outside-unicode-range",
    "control-character-in-input-stream",
    "control-character-reference",
    "disallowed-processing-instruction-target",
    "duplicate-attribute",
    "end-tag-with-attributes",
    "end-tag-with-trailing-solidus",
    "eof-before-tag-name",
    "eof-in-cdata",
    "eof-in-comment",
    "eof-in-doctype",
    "eof-in-processing-instruction",
    "eof-in-script-html-comment-like-text",
    "eof-in-tag",
    "incorrectly-closed-comment",
    "incorrectly-opened-comment",
    "invalid-character-sequence-after-doctype-name",
    "invalid-first-character-of-processing-instruction-target",
    "invalid-first-character-of-tag-name",
    "invalid-processing-instruction-target",
    "missing-attribute-value",
    "missing-doctype-name",
    "missing-doctype-public-identifier",
    "missing-doctype-system-identifier",
    "missing-end-tag-name",
    "missing-quote-before-doctype-public-identifier",
    "missing-quote-before-doctype-system-identifier",
    "missing-semicolon-after-character-reference",
    "missing-whitespace-after-doctype-public-keyword",
    "missing-whitespace-after-doctype-system-keyword",
    "missing-whitespace-before-doctype-name",
    "missing-whitespace-between-attributes",
    "missing-whitespace-between-doctype-public-and-system-identifiers",
    "nested-comment",
    "non-void-html-element-start-tag-with-trailing-solidus",
    "noncharacter-character-reference",
    "noncharacter-in-input-stream",
    "null-character-reference",
    "surrogate-character-reference",
    "surrogate-in-input-stream",
    "unexpected-character-after-doctype-system-identifier",
    "unexpected-character-in-attribute-name",
    "unexpected-character-in-unquoted-attribute-value",
    "unexpected-equals-sign-before-attribute-name",
    "unexpected-null-character",
    "unexpected-solidus-in-tag",
    "unknown-named-character-reference",
  ]
}
