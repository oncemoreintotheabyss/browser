import CSSParser
import StyleOutput

extension FontProperties {
  /// `[ <font-family-name> | <generic-font-family> ]#`: CSS Fonts 4,
  /// section 2.1.
  ///
  /// A family name is a string, or identifiers joined by single spaces
  /// (section 2.1.1). Generic families `StyleOutput` has no case for
  /// (`math`, `ui-serif` and the other `ui-` families, `generic()`) are
  /// valid and left out of the list: the user agent would fall through to
  /// the next family anyway, since none of them matches a font here.
  static func familyList(_ cursor: inout ValueCursor) -> [FontFamily]? {
    var families: [FontFamily] = []
    repeat {
      guard let family = cursor.attempt(familyItem) else { return nil }
      if let family { families.append(family) }
    } while cursor.consumeComma()
    return families
  }

  /// One item of the list; `.some(nil)` for a generic family that is
  /// valid but left out.
  private static func familyItem(_ cursor: inout ValueCursor) -> FontFamily?? {
    switch cursor.next {
    case .token(let token):
      if case .string(let name) = token.kind {
        _ = cursor.consume()
        return .some(.named(name))
      }
      return identifierFamily(&cursor)
    case .function(let function) where function.name.lowercased() == "generic":
      _ = cursor.consume()
      return .some(nil)
    default:
      return nil
    }
  }

  private static let unsupportedGenerics: Set<String> = [
    "math", "ui-monospace", "ui-rounded", "ui-sans-serif", "ui-serif",
  ]

  /// A generic family keyword, or a family name of one or more
  /// identifiers. A keyword cannot be part of a longer name, and the
  /// CSS-wide keywords and `default` cannot be names at all ("UAs must not
  /// consider these keywords as matching the <font-family-name> type").
  private static func identifierFamily(_ cursor: inout ValueCursor) -> FontFamily?? {
    var words: [String] = []
    while case .identifier(let word) = cursor.next?.tokenKind {
      _ = cursor.consume()
      words.append(word)
    }
    guard let first = words.first else { return nil }
    let lowercased = first.lowercased()
    if words.count == 1 {
      if let generic = GenericFontFamily(rawValue: lowercased) { return .some(.generic(generic)) }
      if unsupportedGenerics.contains(lowercased) { return .some(nil) }
    }
    if words.contains(where: isReservedInFamilyName) { return nil }
    return .some(.named(words.joined(separator: " ")))
  }

  /// Whether a word cannot be part of an unquoted family name: a CSS-wide
  /// keyword, `default`, or a generic family.
  static func isReservedInFamilyName(_ word: String) -> Bool {
    let keyword = word.lowercased()
    return CSSWideKeyword(rawValue: keyword) != nil || keyword == "default"
      || GenericFontFamily(rawValue: keyword) != nil || unsupportedGenerics.contains(keyword)
  }
}
