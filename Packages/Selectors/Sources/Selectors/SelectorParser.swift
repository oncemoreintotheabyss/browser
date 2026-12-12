import CSSParser

/// Parses selectors: Selectors Level 4, section 16 "Grammar", with the
/// validity rules of section 3.9.
///
/// It reads component values, which is what `CSSParser` leaves a style
/// rule's prelude as, or text. Create one per stylesheet, with the
/// namespaces that stylesheet declares.
///
/// Every entry point returns `nil` for an invalid selector. A selector list
/// is invalid when any selector in it is: a name this package does not
/// know, a namespace prefix that is not declared, or a token the grammar
/// does not allow there.
public struct SelectorParser: Sendable {
  /// The namespaces a selector may refer to.
  public var namespaces: SelectorNamespaces

  /// The text the component values were parsed from, which their source
  /// ranges refer to: the stylesheet's. The invalid items of a forgiving
  /// selector list keep their text from it. Without it they are dropped,
  /// and serialize as nothing.
  public var source: String?

  public init(namespaces: SelectorNamespaces = SelectorNamespaces(), source: String? = nil) {
    self.namespaces = namespaces
    self.source = source
  }

  /// Parses a `<selector-list>`, as for a style rule's prelude.
  public func parseSelectorList(_ values: [CSSComponentValue]) -> SelectorList? {
    parseSelectorList(values[...], context: SelectorContext())
  }

  /// "Parse a selector" (section 17.1): a `<selector-list>` from text, as
  /// for `querySelector()`.
  public func parseSelectorList(_ text: String) -> SelectorList? {
    reading(text).parseSelectorList(Self.componentValues(of: text))
  }

  /// This parser, reading component values parsed from `text`.
  func reading(_ text: String) -> Self {
    var parser = self
    parser.source = text
    return parser
  }

  /// The component values of `text`.
  static func componentValues(of text: String) -> [CSSComponentValue] {
    var parser = CSSSyntaxParser(text)
    return parser.parseComponentValueList()
  }
}

/// What the selector being parsed is inside of, for the rules that depend
/// on it.
struct SelectorContext {
  /// Whether a pseudo-element may appear. Not inside the arguments of a
  /// pseudo-class.
  var allowsPseudoElements = true

  /// Whether `:has()` may appear. Not inside another `:has()`.
  var allowsHas = true

  /// Whether the selector qualifies a pseudo-element: `::selection:hover`,
  /// and the arguments of `:is()` in `::selection:is(:hover)`. Only user
  /// action pseudo-classes and logical combinations of them are valid
  /// there (section 3.6.3).
  var qualifiesPseudoElement = false

  /// Whether the pseudo-element qualified is `::part()`, after which any
  /// pseudo-class may appear that is not tree-structural and not `:has()`
  /// (CSS Shadow Parts, section 4.2).
  var qualifiesPart = false

  /// Whether the selector must be a compound selector: inside `:host()`,
  /// `:host-context()`, and `::slotted()`, and the logical combinations
  /// within them (CSS Scoping).
  var compoundOnly = false
}

extension SelectorParser {
  /// Parses a `<complex-selector-list>`: complex selectors between commas.
  /// One that is invalid makes the list invalid.
  func parseSelectorList(
    _ values: ArraySlice<CSSComponentValue>,
    context: SelectorContext
  ) -> SelectorList? {
    var selectors: [ComplexSelector] = []
    for group in Self.commaSeparatedGroups(of: values) {
      guard let selector = parseComplexSelector(group, context: context) else { return nil }
      selectors.append(selector)
    }
    return SelectorList(selectors)
  }

  /// The values between each pair of top-level commas. A comma at either
  /// end leaves an empty group there, which no selector grammar accepts.
  static func commaSeparatedGroups(
    of values: ArraySlice<CSSComponentValue>
  ) -> [ArraySlice<CSSComponentValue>] {
    values.split(omittingEmptySubsequences: false) { $0.tokenKind == .comma }
  }
}
