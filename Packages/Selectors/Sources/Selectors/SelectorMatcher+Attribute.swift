import Infra

// Comparing attribute values: Selectors Level 4, sections 6.1 to 6.3.

extension AttributeSelector.Comparison {
  /// Whether the value of an attribute that has a namespace is what this
  /// comparison asks for. Only the `i` flag makes it ignore case: what HTML
  /// says about some attributes' values is about attributes in no
  /// namespace.
  @usableFromInline
  func matchesNamespaced(_ attributeValue: String) -> Bool {
    matches(attributeValue, ignoringASCIICase: caseSensitivity == .insensitive)
  }

  /// Whether values are compared without regard to ASCII case: with the
  /// `i` flag, or with no flag for one of the attributes HTML lists, on an
  /// HTML element in an HTML document (section 6.3).
  @usableFromInline
  func ignoresASCIICase(name: SelectorName, onHTMLElement isHTML: Bool) -> Bool {
    switch caseSensitivity {
    case .documentLanguage:
      isHTML && HTMLAttributeNames.withCaseInsensitiveValues.contains(name.asciiLowercaseName)
    case .insensitive: true
    case .sensitive: false
    }
  }

  /// Whether an attribute's value is what this comparison asks for
  /// (sections 6.1 and 6.2).
  @usableFromInline
  func matches(_ attributeValue: String, ignoringASCIICase: Bool) -> Bool {
    if ignoringASCIICase {
      return Self.matches(attributeValue.asciiLowercased(), matcher, value.asciiLowercased())
    }
    return Self.matches(attributeValue, matcher, value)
  }

  /// Compares code point for code point, which for UTF-8 is byte for byte.
  private static func matches(
    _ attributeValue: String,
    _ matcher: AttributeSelector.Matcher,
    _ expectedValue: String
  ) -> Bool {
    let value = attributeValue.utf8
    let expected = expectedValue.utf8
    switch matcher {
    case .dashMatch:
      return expectedValue.isCodeUnitPrefix(of: attributeValue)
        && (value.count == expected.count || value.dropFirst(expected.count).first == 0x2D)
    case .equals:
      return attributeValue.isIdentical(to: expectedValue)
    case .includes:
      // An empty value, or one with whitespace in it, is no word.
      return !expected.isEmpty
        && value.split(whereSeparator: Self.isWhitespace).contains { $0.elementsEqual(expected) }
    case .prefix:
      return !expected.isEmpty && expectedValue.isCodeUnitPrefix(of: attributeValue)
    case .substring:
      guard !expected.isEmpty, value.count >= expected.count else { return false }
      let lastStart = value.index(value.endIndex, offsetBy: -expected.count)
      return value.indices.contains { $0 <= lastStart && value[$0...].starts(with: expected) }
    case .suffix:
      return !expected.isEmpty && expectedValue.isCodeUnitSuffix(of: attributeValue)
    }
  }

  /// Whether a byte is one of the whitespace code points of section 3.7:
  /// space, tab, line feed, form feed, carriage return.
  private static func isWhitespace(_ byte: UInt8) -> Bool {
    byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0C || byte == 0x0D
  }
}

/// What HTML says about attribute names in selectors.
@usableFromInline
enum HTMLAttributeNames {
  /// The attributes whose values an attribute selector compares without
  /// regard to ASCII case on an HTML element in an HTML document: the list
  /// in HTML, "Case-sensitivity of selectors",
  /// <https://html.spec.whatwg.org/multipage/semantics-other.html#case-sensitivity-of-selectors>.
  @usableFromInline static let withCaseInsensitiveValues: Set<String> = [
    "accept",
    "accept-charset",
    "align",
    "alink",
    "axis",
    "bgcolor",
    "charset",
    "checked",
    "clear",
    "codetype",
    "color",
    "compact",
    "declare",
    "defer",
    "dir",
    "direction",
    "disabled",
    "enctype",
    "face",
    "frame",
    "hreflang",
    "http-equiv",
    "lang",
    "language",
    "link",
    "media",
    "method",
    "multiple",
    "nohref",
    "noresize",
    "noshade",
    "nowrap",
    "readonly",
    "rel",
    "rev",
    "rules",
    "scope",
    "scrolling",
    "selected",
    "shape",
    "target",
    "text",
    "type",
    "valign",
    "valuetype",
    "vlink",
  ]
}
