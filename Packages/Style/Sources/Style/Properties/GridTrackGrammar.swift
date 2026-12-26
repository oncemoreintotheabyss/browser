import CSSParser
import Infra
import StyleOutput

/// The track size grammars of CSS Grid Layout 2, section 7.2: track sizes and breadths, and
/// `grid-auto-columns` and `grid-auto-rows`. `GridTrackListGrammar` reads track lists.
enum GridTrackGrammar {
  /// `<track-size>+`, for `grid-auto-columns` and `grid-auto-rows`.
  static func autoTracks(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var sizes: [SpecifiedTrackSize] = []
    while let size = cursor.attempt({ trackSize(&$0) }) { sizes.append(size) }
    return sizes.isEmpty ? nil : .gridTracks(sizes)
  }

  /// `<track-breadth> | minmax( <inflexible-breadth>, <track-breadth> ) |
  /// fit-content( <length-percentage [0,∞]> )`.
  static func trackSize(_ cursor: inout ValueCursor) -> SpecifiedTrackSize? {
    if case .function(let function) = cursor.next {
      let arguments = function.value.split { $0.tokenKind == .comma }.map(Array.init)
      switch function.name.asciiLowercased() {
      case "minmax":
        guard arguments.count == 2 else { return nil }
        var first = ValueCursor(arguments[0])
        var second = ValueCursor(arguments[1])
        guard let minimum = breadth(&first), first.isAtEnd, !minimum.isFlexible,
          let maximum = breadth(&second), second.isAtEnd
        else { return nil }
        _ = cursor.consume()
        return .minmax(minimum: minimum, maximum: maximum)
      case "fit-content":
        var argument = ValueCursor(arguments.first ?? [])
        guard arguments.count == 1,
          let limit = argument.consumeLength(allowsPercentage: true, range: .nonNegative),
          argument.isAtEnd
        else { return nil }
        _ = cursor.consume()
        return .fitContent(limit)
      default:
        break
      }
    }
    return breadth(&cursor).map(SpecifiedTrackSize.breadth)
  }

  /// `<length-percentage [0,∞]> | <flex [0,∞]> | min-content |
  /// max-content | auto`.
  private static func breadth(_ cursor: inout ValueCursor) -> SpecifiedTrackBreadth? {
    if cursor.consumeKeyword("auto") { return .auto }
    if cursor.consumeKeyword("min-content") { return .minContent }
    if cursor.consumeKeyword("max-content") { return .maxContent }
    if case .dimension(let number, let unit) = cursor.next?.tokenKind,
      unit.asciiLowercased() == "fr", number.value >= 0
    {
      _ = cursor.consume()
      return .flex(number.value)
    }
    return cursor.consumeLength(allowsPercentage: true, range: .nonNegative)
      .map(SpecifiedTrackBreadth.length)
  }
}
