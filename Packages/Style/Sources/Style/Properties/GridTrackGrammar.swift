import CSSParser
import Infra
import StyleOutput

/// The track grammars of CSS Grid Layout 2, section 7.2: track sizes,
/// track lists with `repeat()` expanded, and line names, which are read
/// and dropped (named lines are not carried yet).
enum GridTrackGrammar {
  /// The most tracks one `repeat()` makes, so a stylesheet cannot ask for
  /// millions.
  static let maximumRepetitions = 10_000

  /// `none | <track-list>`; `none` is no tracks.
  static func template(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .gridTracks([]) }
    return trackList(&cursor).map(SpecifiedValue.gridTracks)
  }

  /// `<track-size>+`, for `grid-auto-columns` and `grid-auto-rows`.
  static func autoTracks(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var sizes: [SpecifiedTrackSize] = []
    while let size = cursor.attempt({ trackSize(&$0) }) { sizes.append(size) }
    return sizes.isEmpty ? nil : .gridTracks(sizes)
  }

  /// `[ <line-names>? [ <track-size> | <track-repeat> ] ]+ <line-names>?`.
  static func trackList(_ cursor: inout ValueCursor) -> [SpecifiedTrackSize]? {
    var sizes: [SpecifiedTrackSize] = []
    while !cursor.isAtEnd {
      if skipsLineNames(&cursor) { continue }
      if let repeated = cursor.attempt({ trackRepeat(&$0) }) {
        sizes += repeated
      } else if let size = cursor.attempt({ trackSize(&$0) }) {
        sizes.append(size)
      } else {
        return nil
      }
    }
    return sizes.isEmpty ? nil : sizes
  }

  /// `repeat( <integer [1,∞]>, [ <line-names>? <track-size> ]+ <line-names>? )`.
  private static func trackRepeat(_ cursor: inout ValueCursor) -> [SpecifiedTrackSize]? {
    guard case .function(let function) = cursor.next, function.name.asciiLowercased() == "repeat"
    else { return nil }
    _ = cursor.consume()
    let parts = function.value.split { $0.tokenKind == .comma }
    guard parts.count == 2 else { return nil }
    var count = ValueCursor(Array(parts[0]))
    guard let times = count.consumeInteger(), times >= 1, count.isAtEnd else { return nil }
    var inner = ValueCursor(Array(parts[1]))
    var sizes: [SpecifiedTrackSize] = []
    while !inner.isAtEnd {
      if skipsLineNames(&inner) { continue }
      guard let size = inner.attempt({ trackSize(&$0) }) else { return nil }
      sizes.append(size)
    }
    guard !sizes.isEmpty else { return nil }
    let repetitions = min(times, maximumRepetitions / sizes.count)
    return Array(repeating: sizes, count: max(1, repetitions)).flatMap(\.self)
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

  /// Skips a `[ <custom-ident>* ]` of line names.
  private static func skipsLineNames(_ cursor: inout ValueCursor) -> Bool {
    guard case .block(let block) = cursor.next, block.kind == .squareBracket else { return false }
    _ = cursor.consume()
    return true
  }
}
