import CSSParser
import Selectors

/// `<supports-condition>` of `@supports`: CSS Conditional 3, section 6,
/// with `selector()` from CSS Conditional 4.
///
/// Whether a declaration or selector is supported does not depend on the
/// document, so the condition is evaluated once, while the stylesheet is
/// read. A declaration is supported when `DeclarationParser` keeps it.
enum SupportsCondition {
  /// The condition's result, or nil when it does not match the grammar and
  /// the rule is ignored with its contents.
  static func evaluate(_ values: [CSSComponentValue], namespaces: SelectorNamespaces) -> Bool? {
    var cursor = ValueCursor(values)
    guard let result = condition(&cursor, namespaces), cursor.isAtEnd else { return nil }
    return result
  }

  /// The argument of `@import`'s `supports()`: `<supports-condition> |
  /// <declaration>` (CSS Cascading and Inheritance 5, section 2), or nil
  /// when it is neither.
  static func evaluateImportCondition(_ values: [CSSComponentValue]) -> Bool? {
    evaluate(values, namespaces: SelectorNamespaces()) ?? declaration(values)
  }

  /// `not <in-parens> | <in-parens> [ and <in-parens> ]* | <in-parens> [
  /// or <in-parens> ]*`
  private static func condition(_ cursor: inout ValueCursor, _ namespaces: SelectorNamespaces)
    -> Bool?
  {
    if cursor.consumeKeyword("not") {
      return inParens(&cursor, namespaces).map { !$0 }
    }
    guard let first = inParens(&cursor, namespaces) else { return nil }
    guard let joiner = cursor.nextKeyword, joiner == "and" || joiner == "or" else { return first }
    var results = [first]
    while cursor.consumeKeyword(joiner) {
      guard let result = inParens(&cursor, namespaces) else { return nil }
      results.append(result)
    }
    return joiner == "and" ? !results.contains(false) : results.contains(true)
  }

  /// `( <supports-condition> ) | ( <declaration> ) | selector() |
  /// <general-enclosed>`; the last is false.
  private static func inParens(_ cursor: inout ValueCursor, _ namespaces: SelectorNamespaces)
    -> Bool?
  {
    switch cursor.consume() {
    case .block(let block) where block.kind == .parenthesis:
      var inner = ValueCursor(block.value)
      if let result = inner.attempt({ condition(&$0, namespaces) }), inner.isAtEnd {
        return result
      }
      return declaration(block.value) ?? false
    case .function(let function) where function.name.lowercased() == "selector":
      return SelectorParser(namespaces: namespaces).parseSelectorList(function.value) != nil
    case .function:
      return false
    default:
      return nil
    }
  }

  /// `<declaration>`: whether it is supported, or nil when the parentheses
  /// do not hold a declaration.
  static func declaration(_ values: [CSSComponentValue]) -> Bool? {
    var items = values.filter { !$0.isWhitespace }
    guard items.count >= 2, case .identifier(let name) = items[0].tokenKind,
      items[1].tokenKind == .colon
    else { return nil }
    var isImportant = false
    if items.count >= 4, case .identifier(let last) = items[items.count - 1].tokenKind,
      last.lowercased() == "important", items[items.count - 2].tokenKind == .delimiter("!")
    {
      isImportant = true
      items.removeLast(2)
    }
    let value = Array(items.dropFirst(2))
    guard !value.contains(where: { $0.tokenKind == .semicolon }) else { return nil }
    let declaration = CSSDeclaration(
      name: name,
      value: value,
      isImportant: isImportant,
      sourceRange: 0..<0
    )
    return !DeclarationParser.parse(declaration).isEmpty
  }
}
