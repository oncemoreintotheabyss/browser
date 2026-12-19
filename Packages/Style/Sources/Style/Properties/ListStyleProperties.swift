import Infra
import StyleOutput

/// `list-style-type`, `list-style-position`, and the `list-style`
/// shorthand: CSS Lists 3, sections 3.4 to 3.6.
///
/// `list-style-image` is not supported: `StyleOutput` has no images yet.
/// The shorthand matches `none` for it and refuses any other image.
enum ListStyleProperties {
  static let listStylePosition = PropertyDefinition.keyword(
    .listStylePosition, ValueGrammar.keywords(of: ListStylePosition.self))

  static let listStyleType = PropertyDefinition.longhand(.listStyleType) { cursor in
    type(&cursor).map(SpecifiedValue.listStyleType)
  }

  /// `<counter-style> | <string> | none`. A counter style is named by a
  /// `<custom-ident>`; the predefined names are matched in ASCII lowercase,
  /// as CSS Counter Styles 3, section 2.1, says, and others kept as written.
  static func type(_ cursor: inout ValueCursor) -> ListStyleType? {
    switch cursor.next?.tokenKind {
    case .identifier(let name):
      let lowercased = name.asciiLowercased()
      guard CSSWideKeyword(rawValue: lowercased) == nil, lowercased != "default" else {
        return nil
      }
      _ = cursor.consume()
      if lowercased == "none" { return ListStyleType.none }
      return .counterStyle(CounterStyle.isPredefined(lowercased) ? lowercased : name)
    case .string(let text):
      _ = cursor.consume()
      return .string(text)
    default:
      return nil
    }
  }

  /// `<'list-style-position'> || <'list-style-image'> || <'list-style-type'>`
  /// (section 3.6). A lone `none` sets both the image and the type, which
  /// is the type's `none` here.
  static let listStyle = PropertyDefinition(
    longhands: [.physical(.listStylePosition), .physical(.listStyleType)]
  ) { cursor in
    var position: SpecifiedValue?
    var type: ListStyleType?
    var noneCount = 0
    while !cursor.isAtEnd {
      if position == nil,
        let value = ValueGrammar.keyword(
          &cursor, ValueGrammar.keywords(of: ListStylePosition.self))
      {
        position = value
      } else if cursor.consumeKeyword("none") {
        noneCount += 1
      } else if type == nil, let value = Self.type(&cursor) {
        type = value
      } else {
        return nil
      }
    }
    // Each `none` is the image's or the type's: at most two, and two only
    // when no other type is given.
    guard noneCount <= (type == nil ? 2 : 1), position != nil || type != nil || noneCount > 0
    else { return nil }
    let resolvedType = type ?? (noneCount > 0 ? ListStyleType.none : nil)
    return [
      position.map(DeclaredValue.specified) ?? .cssWide(.initial),
      resolvedType.map { .specified(.listStyleType($0)) } ?? .cssWide(.initial),
    ]
  }
}
