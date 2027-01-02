import CSSParser
import StyleOutput

/// The properties of tables and their parts:
/// [CSS Tables 3](https://drafts.csswg.org/css-tables-3/).
enum TableProperties {
  static let borderCollapse = PropertyDefinition.keyword(
    .borderCollapse, ValueGrammar.keywords(of: BorderCollapse.self))

  /// `<length [0,∞]>{1,2}`: the horizontal spacing, then the vertical when
  /// it differs.
  static let borderSpacing = PropertyDefinition.longhand(.borderSpacing) { cursor in
    guard let horizontal = length(&cursor) else { return nil }
    guard let vertical = cursor.attempt(length) else { return .list([horizontal]) }
    return .list([horizontal, vertical])
  }

  /// `border-spacing`'s components as CSSOM writes them: one when both are the
  /// same.
  static func spacing(of components: [CSSComponentValue]) -> String? {
    let lengths = components.compactMap(SpecifiedComponent.length)
    guard lengths.count == components.count, let first = lengths.first else { return nil }
    return lengths.allSatisfy { $0 == first } ? first : lengths.joined(separator: " ")
  }

  static let captionSide = PropertyDefinition.keyword(
    .captionSide, ValueGrammar.keywords(of: CaptionSide.self))

  static let emptyCells = PropertyDefinition.keyword(
    .emptyCells, ValueGrammar.keywords(of: EmptyCells.self))

  static let tableLayout = PropertyDefinition.keyword(
    .tableLayout, ValueGrammar.keywords(of: TableLayoutMode.self))

  private static func length(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    cursor.consumeLength(allowsPercentage: false, range: .nonNegative)
      .map(SpecifiedValue.length)
  }
}
