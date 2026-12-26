import CSSParser
import StyleOutput

/// `grid-template`: CSS Grid Layout 2, section 7.4. `none`, `<'grid-template-rows'> /
/// <'grid-template-columns'>`, or rows written beside the strings of their areas:
/// `[ <line-names>? <string> <track-size>? <line-names>? ]+ [ / <explicit-track-list> ]?`.
enum GridTemplateShorthand {
  static let definition = PropertyDefinition(
    longhands: [
      .physical(.gridTemplateRows), .physical(.gridTemplateColumns),
      .physical(.gridTemplateAreas),
    ]
  ) { cursor in
    longhands(&cursor).map { $0.map(DeclaredValue.specified) }
  }

  /// The rows, columns, and areas, consuming the rest of the cursor.
  static func longhands(_ cursor: inout ValueCursor) -> [SpecifiedValue]? {
    if cursor.remaining.count == 1, cursor.consumeKeyword("none") {
      return [.gridTrackList([]), .gridTrackList([]), .gridTemplateAreas(.none)]
    }
    let parts = slashSeparated(&cursor)
    guard parts.count <= 2 else { return nil }
    var rows = parts[0]
    var columns = parts.count == 2 ? parts[1] : nil
    if var columns, let rowList = whole(&rows, GridTrackListGrammar.template),
      let columnList = whole(&columns, GridTrackListGrammar.template)
    {
      return [rowList, columnList, .gridTemplateAreas(.none)]
    }
    rows.position = 0
    columns?.position = 0
    return withAreas(rows: &rows, columns: &columns)
  }

  /// The form that writes the rows beside the strings of their areas.
  private static func withAreas(
    rows: inout ValueCursor, columns: inout ValueCursor?
  ) -> [SpecifiedValue]? {
    guard let (rowList, strings) = rowsWithAreas(&rows),
      let areas = GridTemplateAreasGrammar.areas(rows: strings)
    else { return nil }
    var columnList: [SpecifiedTrackListComponent] = []
    if var columns {
      guard let list = whole(&columns, GridTrackListGrammar.explicitTrackList) else { return nil }
      columnList = list
    }
    return [.gridTrackList(rowList), .gridTrackList(columnList), .gridTemplateAreas(areas)]
  }

  /// `[ <line-names>? <string> <track-size>? <line-names>? ]+`: the rows' track list, a row
  /// `auto` when its size is left out and the names between two rows merged, and the strings.
  private static func rowsWithAreas(
    _ cursor: inout ValueCursor
  ) -> ([SpecifiedTrackListComponent], [String])? {
    var rows: [SpecifiedTrackListComponent] = []
    var strings: [String] = []
    var names: [String] = []
    // Sets of line names since the last string: one before the first row or after the last,
    // two between rows.
    var nameSets = 0
    while let next = cursor.consume() {
      if case .block(let block) = next, block.kind == .squareBracket {
        guard let more = GridTrackListGrammar.lineNames(in: block) else { return nil }
        names += more
        nameSets += 1
        guard nameSets <= (strings.isEmpty ? 1 : 2) else { return nil }
        continue
      }
      guard case .string(let string) = next.tokenKind else { return nil }
      if !names.isEmpty { rows.append(.lineNames(names)) }
      names = []
      nameSets = 0
      strings.append(string)
      rows.append(.size(cursor.attempt { GridTrackGrammar.trackSize(&$0) } ?? .breadth(.auto)))
    }
    guard !strings.isEmpty, nameSets <= 1 else { return nil }
    if !names.isEmpty { rows.append(.lineNames(names)) }
    return (rows, strings)
  }

  /// The rest of the cursor, consumed, as a cursor for each part between slashes.
  static func slashSeparated(_ cursor: inout ValueCursor) -> [ValueCursor] {
    let parts = Array(cursor.remaining).split(omittingEmptySubsequences: false) {
      $0.tokenKind == .delimiter("/")
    }
    while cursor.consume() != nil {}
    return parts.map { ValueCursor(Array($0)) }
  }

  /// `parse` matched against the whole of the cursor.
  static func whole<Value>(
    _ cursor: inout ValueCursor, _ parse: (inout ValueCursor) -> Value?
  ) -> Value? {
    guard let value = parse(&cursor), cursor.isAtEnd else { return nil }
    return value
  }
}
