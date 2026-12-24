import CSSParser
import Selectors

extension StylesheetReader {
  /// `@scope [(<scope-start>)]? [to (<scope-end>)]? { <block-contents> }`:
  /// CSS Cascading and Inheritance 6, section 2.5. Its rules carry the
  /// scope, and its declarations are a nested declarations rule matching
  /// `:where(:scope)`.
  mutating func readScope(_ rule: CSSAtRule, children: [CSSRule], in context: Context) {
    guard let range = scopeRange(rule.prelude, in: context) else { return }
    var nested = context
    nested.scopes.append(range)
    nested.parentSelectors = Self.scopingRoot
    nested.isScopeBody = true
    read(children, in: nested)
  }

  /// `:where(:scope)`, what `&` stands for in an `@scope` rule's body
  /// (section 2.5.2).
  static let scopingRoot = SelectorParser().parseSelectorList(":where(:scope)") ?? SelectorList([])

  /// The prelude's range, or nil when it is invalid.
  ///
  /// Without `<scope-start>`, the roots are the parent style rule's
  /// elements, or the enclosing scope's roots; at the top level they are
  /// the stylesheet's owner node's parent, which is not known here, so that
  /// rule is dropped.
  private func scopeRange(_ prelude: [CSSComponentValue], in context: Context) -> ScopeRange? {
    var cursor = ValueCursor(prelude)
    let start: SelectorList
    if let values = Self.parenthesized(cursor.next) {
      _ = cursor.consume()
      guard let parsed = scopeStart(values, in: context) else { return nil }
      start = parsed
    } else if context.isScopeBody {
      start = SelectorParser().parseSelectorList(":scope") ?? SelectorList([])
    } else if let parent = context.parentSelectors {
      start = parent
    } else {
      return nil
    }
    var end: SelectorList?
    if cursor.consumeKeyword("to") {
      guard let values = Self.parenthesized(cursor.consume()),
        let parsed = scopedSelectors(values),
        !parsed.selectors.contains(where: { $0.pseudoElement != nil })
      else { return nil }
      end = parsed
    }
    guard cursor.isAtEnd else { return nil }
    return ScopeRange(start: start, end: end)
  }

  /// `<scope-start>`: scoped by the enclosing `@scope`, relative to the
  /// parent style rule when nested in one, otherwise a plain selector list.
  /// A pseudo-element cannot be a root.
  private func scopeStart(_ values: [CSSComponentValue], in context: Context) -> SelectorList? {
    let parser = SelectorParser(namespaces: namespaces, source: text)
    let selectors: SelectorList?
    if context.isScopeBody {
      selectors = scopedSelectors(values)
    } else if let parent = context.parentSelectors {
      selectors = parser.parseNestedSelectorList(values)?.replacingNestingSelector(with: parent)
    } else {
      selectors = parser.parseSelectorList(values)
    }
    guard let selectors, !selectors.selectors.contains(where: { $0.pseudoElement != nil }) else {
      return nil
    }
    return selectors
  }

  /// A selector list in an `@scope` rule (section 2.5.2): a selector with
  /// neither `:scope` nor `&`, or one that starts with a combinator, is
  /// relative to `:where(:scope)`; `&` is `:where(:scope)`.
  func scopedSelectors(_ values: [CSSComponentValue]) -> SelectorList? {
    let parser = SelectorParser(namespaces: namespaces, source: text)
    var selectors: [ComplexSelector] = []
    for group in Self.commaSeparatedGroups(values) {
      if let absolute = parser.parseSelectorList(group),
        absolute.selectors.allSatisfy(\.containsScope)
      {
        selectors += absolute.selectors
      } else if let nested = parser.parseNestedSelectorList(group) {
        selectors += nested.replacingNestingSelector(with: Self.scopingRoot).selectors
      } else {
        return nil
      }
    }
    return selectors.isEmpty ? nil : SelectorList(selectors)
  }

  /// The values between top-level commas.
  private static func commaSeparatedGroups(_ values: [CSSComponentValue]) -> [[CSSComponentValue]] {
    values.split(separator: .comma, omittingEmptySubsequences: false).map(Array.init)
  }

  /// The contents of a `()`-block.
  private static func parenthesized(_ value: CSSComponentValue?) -> [CSSComponentValue]? {
    guard case .block(let block) = value, block.kind == .parenthesis else { return nil }
    return block.value
  }
}
