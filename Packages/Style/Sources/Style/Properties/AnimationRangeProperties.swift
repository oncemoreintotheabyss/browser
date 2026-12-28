/// `animation-range-start`, `animation-range-end`, and their shorthand
/// `animation-range`, where on its timeline an animation runs:
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/#propdef-animation-range).
/// Neither inherits. Nothing animates yet, and `StyleOutput` does not
/// carry them.
enum AnimationRangeProperties {
  static let startProperty = UncarriedProperty(name: "animation-range-start", isInherited: false)
  static let endProperty = UncarriedProperty(name: "animation-range-end", isInherited: false)

  /// `[ normal | <length-percentage> | <timeline-range-name> <length-percentage>? ]#`,
  /// initially `normal`.
  static let animationRangeStart = PropertyDefinition.uncarried(startProperty) { cursor in
    TimelineGrammar.list(&cursor, boundary)
  }

  /// The same grammar as `animation-range-start`.
  static let animationRangeEnd = PropertyDefinition.uncarried(endProperty) { cursor in
    TimelineGrammar.list(&cursor, boundary)
  }

  /// `[ <'animation-range-start'> <'animation-range-end'>? ]#`. "If
  /// `<'animation-range-end'>` is omitted and `<'animation-range-start'>`
  /// includes a `<timeline-range-name>` component, then
  /// `animation-range-end` is set to that same `<timeline-range-name>` and
  /// 100%. Otherwise, any omitted longhand is set to its initial value."
  static let animationRange = PropertyDefinition(
    longhands: [.uncarried(startProperty), .uncarried(endProperty)]
  ) { cursor in
    var items: [[SpecifiedValue?]] = []
    repeat {
      guard let start = boundary(&cursor) else { return nil }
      let end = cursor.attempt(boundary) ?? impliedEnd(of: start)
      items.append([start, end])
    } while cursor.consumeComma()
    return TimelineGrammar.longhandLists(items, initial: [.keyword("normal"), .keyword("normal")])
  }

  /// `<timeline-range-name>`.
  private static let rangeNames: Set<String> = [
    "contain", "cover", "entry", "entry-crossing", "exit", "exit-crossing", "scroll",
  ]

  /// `normal | <length-percentage> | <timeline-range-name> <length-percentage>?`:
  /// a range name and its offset are a list of the two.
  private static func boundary(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    if let length = ValueGrammar.lengthPercentage(&cursor) { return length }
    guard let name = ValueGrammar.keyword(&cursor, rangeNames) else { return nil }
    guard let offset = ValueGrammar.lengthPercentage(&cursor) else { return name }
    return .list([name, offset])
  }

  /// The end of a range whose start is a range name: that name at 100%.
  private static func impliedEnd(of start: SpecifiedValue) -> SpecifiedValue? {
    let name: SpecifiedValue
    switch start {
    case .keyword(let keyword) where keyword != "normal": name = start
    case .list(let parts): name = parts[0]
    default: return nil
    }
    return .list([name, .length(.percent(100))])
  }
}
