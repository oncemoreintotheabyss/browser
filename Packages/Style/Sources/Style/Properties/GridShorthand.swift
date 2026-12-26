import StyleOutput

/// `grid`: CSS Grid Layout 2, section 7.8. `<'grid-template'>`, which sets the auto longhands
/// to their initial values, or an explicit grid on one axis and auto tracks on the other:
/// `<'grid-template-rows'> / [ auto-flow && dense? ] <'grid-auto-columns'>?` or
/// `[ auto-flow && dense? ] <'grid-auto-rows'>? / <'grid-template-columns'>`.
enum GridShorthand {
  static let definition = PropertyDefinition(
    longhands: [
      .physical(.gridTemplateRows), .physical(.gridTemplateColumns),
      .physical(.gridTemplateAreas), .physical(.gridAutoRows), .physical(.gridAutoColumns),
      .physical(.gridAutoFlow),
    ]
  ) { cursor in
    longhands(&cursor).map { $0.map(DeclaredValue.specified) }
  }

  private static let autoTrack = SpecifiedValue.gridTracks([.breadth(.auto)])

  private static func longhands(_ cursor: inout ValueCursor) -> [SpecifiedValue]? {
    if let template = cursor.attempt({ GridTemplateShorthand.longhands(&$0) }) {
      return template + [autoTrack, autoTrack, .keyword(GridAutoFlow.row.rawValue)]
    }
    let parts = GridTemplateShorthand.slashSeparated(&cursor)
    guard parts.count == 2 else { return nil }
    var (rows, columns) = (parts[0], parts[1])
    let none = SpecifiedValue.gridTrackList([])
    if let (isDense, autoRows) = autoFlow(&rows),
      let columnList = GridTemplateShorthand.whole(&columns, GridTrackListGrammar.template)
    {
      let flow = isDense ? GridAutoFlow.rowDense : .row
      return [
        none, columnList, .gridTemplateAreas(.none), autoRows, autoTrack, .keyword(flow.rawValue),
      ]
    }
    (rows, columns) = (parts[0], parts[1])
    guard let (isDense, autoColumns) = autoFlow(&columns),
      let rowList = GridTemplateShorthand.whole(&rows, GridTrackListGrammar.template)
    else { return nil }
    let flow = isDense ? GridAutoFlow.columnDense : .column
    return [
      rowList, none, .gridTemplateAreas(.none), autoTrack, autoColumns, .keyword(flow.rawValue),
    ]
  }

  /// `[ auto-flow && dense? ] <auto-tracks>?` to the end of the cursor: whether it is dense, and
  /// the auto tracks, `auto` when left out.
  private static func autoFlow(_ cursor: inout ValueCursor) -> (Bool, SpecifiedValue)? {
    var isAutoFlow = false
    var isDense = false
    while true {
      if !isAutoFlow, cursor.consumeKeyword("auto-flow") {
        isAutoFlow = true
      } else if !isDense, cursor.consumeKeyword("dense") {
        isDense = true
      } else {
        break
      }
    }
    guard isAutoFlow else { return nil }
    guard !cursor.isAtEnd else { return (isDense, autoTrack) }
    return GridTemplateShorthand.whole(&cursor, GridTrackGrammar.autoTracks).map { (isDense, $0) }
  }
}
