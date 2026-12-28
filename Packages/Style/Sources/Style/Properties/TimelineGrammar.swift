import CSSParser

/// The value grammars the scroll and view timeline properties share:
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/).
enum TimelineGrammar {
  /// `<item>#`: one value per item, in order.
  static func list(
    _ cursor: inout ValueCursor, _ item: (inout ValueCursor) -> SpecifiedValue?
  ) -> SpecifiedValue? {
    var items: [SpecifiedValue] = []
    repeat {
      guard let value = item(&cursor) else { return nil }
      items.append(value)
    } while cursor.consumeComma()
    return .list(items)
  }

  /// `none | <dashed-ident>`: a timeline's name, kept as written.
  static func name(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .keyword("none") }
    return dashedIdent(&cursor)
  }

  /// `<dashed-ident>`: an identifier that starts with two dashes,
  /// case-sensitive.
  static func dashedIdent(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    guard case .identifier(let name) = cursor.next?.tokenKind, name.hasPrefix("--") else {
      return nil
    }
    _ = cursor.consume()
    return .customIdent(name)
  }

  /// `block | inline | x | y`.
  static func axis(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    ValueGrammar.keyword(&cursor, ["block", "inline", "x", "y"])
  }

  /// `[ none | <dashed-ident> ]#`.
  static func names(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    list(&cursor, name)
  }

  /// `[ block | inline | x | y ]#`.
  static func axes(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    list(&cursor, axis)
  }

  /// The values of a timeline shorthand's longhands, each a list with an
  /// item per item of the shorthand, its initial value where the item
  /// leaves the longhand out.
  static func longhandLists(
    _ items: [[SpecifiedValue?]], initial: [SpecifiedValue]
  ) -> [DeclaredValue] {
    initial.indices.map { longhand in
      .specified(.list(items.map { $0[longhand] ?? initial[longhand] }))
    }
  }
}
