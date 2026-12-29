import CSSParser

/// `page`: `auto | <custom-ident>`, initially `auto`, not inherited; the
/// named page type a box is printed on:
/// [CSS Paged Media 3](https://drafts.csswg.org/css-page-3/#using-named-pages).
/// Nothing paginates yet, and `StyleOutput` does not carry it.
enum PageProperty {
  static let property = UncarriedProperty(name: "page", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    guard case .identifier(let identifier) = cursor.next?.tokenKind else { return nil }
    let lowercased = identifier.asciiLowercased()
    if lowercased == "auto" {
      _ = cursor.consume()
      return .keyword("auto")
    }
    guard lowercased != "default", CSSWideKeyword(rawValue: lowercased) == nil else { return nil }
    _ = cursor.consume()
    return .customIdent(identifier)
  }
}
