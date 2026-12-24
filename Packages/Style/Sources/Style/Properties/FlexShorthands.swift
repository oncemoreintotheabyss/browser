import StyleOutput

/// `flex`, `flex-flow`, and `gap`: CSS Flexible Box Layout 1, sections
/// 5.3 and 7.1, and CSS Box Alignment 3, section 8.3.
enum FlexShorthands {
  /// `none | [ <'flex-grow'> <'flex-shrink'>? || <'flex-basis'> ]`. A
  /// grow factor given alone leaves shrink at 1 and basis at `0%`, as Blink,
  /// Gecko, and WebKit set it and web-platform-tests expect (section 7.1
  /// says 0); `none` is `0 0 auto`, and `auto` (a basis alone) is `1 1 auto`.
  static let flex = PropertyDefinition(
    longhands: [.physical(.flexGrow), .physical(.flexShrink), .physical(.flexBasis)]
  ) { cursor in
    if cursor.consumeKeyword("none") {
      guard cursor.isAtEnd else { return nil }
      return [.specified(.number(0)), .specified(.number(0)), .specified(.keyword("auto"))]
    }
    var grow: Double?
    var shrink: Double?
    var basis: SpecifiedValue?
    while !cursor.isAtEnd {
      if grow == nil, let number = cursor.attempt({ $0.consumeNumber(range: .nonNegative) }) {
        grow = number
        shrink = cursor.attempt { $0.consumeNumber(range: .nonNegative) }
      } else if basis == nil, let value = cursor.attempt({ FlexProperties.basis(&$0) }) {
        basis = value
      } else {
        return nil
      }
    }
    guard grow != nil || basis != nil else { return nil }
    return [
      .specified(.number(grow ?? 1)),
      .specified(.number(shrink ?? 1)),
      .specified(basis ?? .length(.percent(0))),
    ]
  }

  /// `<'flex-direction'> || <'flex-wrap'>`.
  static let flexFlow = PropertyDefinition(
    longhands: [.physical(.flexDirection), .physical(.flexWrap)]
  ) { cursor in
    var direction: SpecifiedValue?
    var wrap: SpecifiedValue?
    let directions = ValueGrammar.keywords(of: FlexDirection.self)
    let wraps = ValueGrammar.keywords(of: FlexWrap.self)
    while !cursor.isAtEnd {
      if direction == nil, let value = ValueGrammar.keyword(&cursor, directions) {
        direction = value
      } else if wrap == nil, let value = ValueGrammar.keyword(&cursor, wraps) {
        wrap = value
      } else {
        return nil
      }
    }
    guard direction != nil || wrap != nil else { return nil }
    // A longhand left out is its initial value, as written, so that it serializes as one.
    return [
      .specified(direction ?? .keyword(FlexDirection.row.rawValue)),
      .specified(wrap ?? .keyword(FlexWrap.noWrap.rawValue)),
    ]
  }

  /// `<'row-gap'> <'column-gap'>?`, the column gap the row gap when left out.
  static let gap = PropertyDefinition(
    longhands: [.physical(.rowGap), .physical(.columnGap)]
  ) { cursor in
    guard let row = FlexProperties.gap(&cursor) else { return nil }
    let column = cursor.isAtEnd ? row : FlexProperties.gap(&cursor)
    guard let column, cursor.isAtEnd else { return nil }
    return [.specified(row), .specified(column)]
  }
}
