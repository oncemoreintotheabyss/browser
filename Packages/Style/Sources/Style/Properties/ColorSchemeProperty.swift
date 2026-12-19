import CSSParser
import Infra

/// `color-scheme`: CSS Color Adjust 1, section 2.1. Read by Style itself,
/// for `light-dark()` and the system colors, not by `StyleOutput`.
enum ColorSchemeProperty {
  static let definition = PropertyDefinition(longhands: [.colorScheme]) { cursor in
    parse(&cursor).map { [.specified(.colorScheme($0))] }
  }

  /// `normal | [ light | dark | <custom-ident> ]+ && only?`. A
  /// `<custom-ident>` is not `normal`, `none`, `only`, or a CSS-wide
  /// keyword; `only` comes before or after the list, not inside it.
  static func parse(_ cursor: inout ValueCursor) -> ColorSchemeValue? {
    if cursor.consumeKeyword("normal") { return cursor.isAtEnd ? .normal : nil }
    var value = ColorSchemeValue()
    var isOnlyLast = false
    while !cursor.isAtEnd {
      guard !isOnlyLast, case .identifier(let name) = cursor.consume()?.tokenKind else {
        return nil
      }
      let lowercased = name.asciiLowercased()
      if lowercased == "only" {
        guard !value.isOnly else { return nil }
        value.isOnly = true
        isOnlyLast = !value.schemes.isEmpty
        continue
      }
      guard !excluded.contains(lowercased) else { return nil }
      value.schemes.append(ColorScheme(rawValue: lowercased) != nil ? lowercased : name)
    }
    return value.schemes.isEmpty ? nil : value
  }

  /// The page's supported color schemes from a `meta name=color-scheme`
  /// element's `content` (HTML, section 4.2.5.4): the value parsed as
  /// `color-scheme`, or nil when it does not parse.
  static func parse(content: String) -> ColorSchemeValue? {
    var parser = CSSSyntaxParser(content)
    var cursor = ValueCursor(parser.parseComponentValueList().filter { !$0.isWhitespace })
    return parse(&cursor)
  }

  private static let excluded: Set<String> = [
    "default", "inherit", "initial", "none", "normal", "revert", "revert-layer", "unset",
  ]
}
