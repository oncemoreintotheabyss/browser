import CSSParser
import Infra
import StyleOutput

/// The track lists of `grid-template-columns` and `grid-template-rows`: CSS Grid Layout 2,
/// section 7.2, with their line names and `repeat()`s kept as written.
enum GridTrackListGrammar {
  /// The most tracks one integer `repeat()` makes, so a stylesheet cannot ask for millions.
  static let maximumTracks = 10_000

  /// `none | <track-list> | <auto-track-list>`; `none` is no components.
  static func template(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("none") { return .gridTrackList([]) }
    return trackList(&cursor).map(SpecifiedValue.gridTrackList)
  }

  /// `<track-list> | <auto-track-list>`: line names, sizes, and `repeat()`s, with at least one
  /// track, and at most one `auto-fill` or `auto-fit` repetition, beside which every size is a
  /// `<fixed-size>`.
  static func trackList(_ cursor: inout ValueCursor) -> [SpecifiedTrackListComponent]? {
    guard let components = components(&cursor, allowsRepetition: true) else { return nil }
    let sizes = components.flatMap(\.sizes)
    let autoRepetitions = components.filter(\.isAutoRepetition).count
    guard !sizes.isEmpty, autoRepetitions <= 1 else { return nil }
    guard autoRepetitions == 0 || sizes.allSatisfy(\.isFixed) else { return nil }
    return components
  }

  /// `<explicit-track-list>`: `[ <line-names>? <track-size> ]+ <line-names>?`, no `repeat()`.
  static func explicitTrackList(_ cursor: inout ValueCursor) -> [SpecifiedTrackListComponent]? {
    guard let components = components(&cursor, allowsRepetition: false),
      components.contains(where: { !$0.sizes.isEmpty })
    else { return nil }
    return components
  }

  /// `[ <line-names>? [ <track-size> | <track-repeat> ] ]* <line-names>?` to the end of the
  /// cursor, with no two sets of line names side by side; nil when anything else is there.
  private static func components(
    _ cursor: inout ValueCursor, allowsRepetition: Bool
  ) -> [SpecifiedTrackListComponent]? {
    var components: [SpecifiedTrackListComponent] = []
    var followsNames = false
    while !cursor.isAtEnd {
      if case .block(let block) = cursor.next, block.kind == .squareBracket {
        guard !followsNames, let names = lineNames(in: block) else { return nil }
        _ = cursor.consume()
        if !names.isEmpty { components.append(.lineNames(names)) }
        followsNames = true
        continue
      }
      followsNames = false
      if allowsRepetition, let repetition = cursor.attempt({ trackRepeat(&$0) }) {
        components.append(repetition)
      } else if let size = cursor.attempt({ GridTrackGrammar.trackSize(&$0) }) {
        components.append(.size(size))
      } else {
        return nil
      }
    }
    return components
  }

  /// `repeat( [ <integer [1,∞]> | auto-fill | auto-fit ] , [ <line-names>? <track-size> ]+
  /// <line-names>? )`; an integer count is cut down to `maximumTracks` tracks.
  private static func trackRepeat(_ cursor: inout ValueCursor) -> SpecifiedTrackListComponent? {
    guard case .function(let function) = cursor.next, function.name.asciiLowercased() == "repeat"
    else { return nil }
    _ = cursor.consume()
    let parts = function.value.split { $0.tokenKind == .comma }
    guard parts.count == 2 else { return nil }
    var countCursor = ValueCursor(Array(parts[0]))
    guard var count = repetitionCount(&countCursor), countCursor.isAtEnd else { return nil }
    var inner = ValueCursor(Array(parts[1]))
    guard let components = components(&inner, allowsRepetition: false) else { return nil }
    let sizeCount = components.flatMap(\.sizes).count
    guard sizeCount > 0 else { return nil }
    if case .times(let times) = count {
      count = .times(max(1, min(times, maximumTracks / sizeCount)))
    }
    return .repetition(count: count, components: components)
  }

  private static func repetitionCount(_ cursor: inout ValueCursor) -> GridTrackRepetition.Count? {
    if cursor.consumeKeyword("auto-fill") { return .autoFill }
    if cursor.consumeKeyword("auto-fit") { return .autoFit }
    guard let times = cursor.consumeInteger(), times >= 1 else { return nil }
    return .times(times)
  }

  /// The names in a `[ <custom-ident>* ]`, or nil when one is not a line name.
  static func lineNames(in block: CSSSimpleBlock) -> [String]? {
    var cursor = ValueCursor(block.value)
    var names: [String] = []
    while !cursor.isAtEnd {
      guard let name = GridProperties.lineName(&cursor) else { return nil }
      names.append(name)
    }
    return names
  }
}

extension SpecifiedTrackListComponent {
  /// The sizes it holds, a repetition's once through.
  var sizes: [SpecifiedTrackSize] {
    switch self {
    case .lineNames: []
    case .size(let size): [size]
    case .repetition(_, let components): components.flatMap(\.sizes)
    }
  }

  var isAutoRepetition: Bool {
    if case .repetition(let count, _) = self { count.isAuto } else { false }
  }
}
