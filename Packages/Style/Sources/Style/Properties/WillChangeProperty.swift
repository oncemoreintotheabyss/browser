import CSSParser

/// `will-change`: `auto | <animateable-feature>#`, initially `auto`, not
/// inherited; what an author expects to change on an element soon:
/// [CSS Will Change 1](https://drafts.csswg.org/css-will-change-1/#will-change).
/// Nothing composites ahead of a change yet, and `StyleOutput` does not
/// carry it.
enum WillChangeProperty {
  static let property = UncarriedProperty(name: "will-change", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    var features: [SpecifiedValue] = []
    repeat {
      guard let feature = feature(&cursor) else { return nil }
      features.append(feature)
    } while cursor.consumeComma()
    return .list(features)
  }

  /// `scroll-position | contents | <custom-ident>`: a property's name is
  /// a `<custom-ident>`, kept as written.
  private static func feature(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard case .identifier(let identifier) = cursor.next?.tokenKind else { return nil }
    let lowercased = identifier.asciiLowercased()
    if ["contents", "scroll-position"].contains(lowercased) {
      _ = cursor.consume()
      return .keyword(lowercased)
    }
    let isExcluded = excludedIdentifiers.contains(lowercased)
    guard !isExcluded, CSSWideKeyword(rawValue: lowercased) == nil else { return nil }
    _ = cursor.consume()
    return .customIdent(identifier)
  }

  /// The keywords `<animateable-feature>`'s `<custom-ident>` excludes,
  /// besides the CSS-wide keywords: `default` (CSS Values 4, section
  /// 4.2) and those the specification names.
  private static let excludedIdentifiers: Set<String> = [
    "all", "auto", "default", "none", "will-change",
  ]
}
