/// `view-timeline-name`, `view-timeline-axis`, `view-timeline-inset`, and
/// their shorthand `view-timeline`, which name an element's visibility in
/// its scroll container as a timeline:
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/#propdef-view-timeline).
/// None inherit. Nothing animates yet, and `StyleOutput` does not carry them.
enum ViewTimelineProperties {
  static let nameProperty = UncarriedProperty(name: "view-timeline-name", isInherited: false)
  static let axisProperty = UncarriedProperty(name: "view-timeline-axis", isInherited: false)
  static let insetProperty = UncarriedProperty(name: "view-timeline-inset", isInherited: false)

  /// `[ none | <dashed-ident> ]#`, initially `none`.
  static let viewTimelineName = PropertyDefinition.uncarried(nameProperty, TimelineGrammar.names)

  /// `[ block | inline | x | y ]#`, initially `block`.
  static let viewTimelineAxis = PropertyDefinition.uncarried(axisProperty, TimelineGrammar.axes)

  /// `[ [ auto | <length-percentage> ]{1,2} ]#`, initially `auto`.
  static let viewTimelineInset = PropertyDefinition.uncarried(insetProperty) { cursor in
    TimelineGrammar.list(&cursor, inset)
  }

  /// `[ <'view-timeline-name'> [ <'view-timeline-axis'> || <'view-timeline-inset'> ]? ]#`.
  static let viewTimeline = PropertyDefinition(
    longhands: [nameProperty, axisProperty, insetProperty].map(PropertyID.uncarried)
  ) { cursor in
    var items: [[SpecifiedValue?]] = []
    repeat {
      guard let name = TimelineGrammar.name(&cursor) else { return nil }
      var axis: SpecifiedValue?
      var inset: SpecifiedValue?
      while true {
        if axis == nil, let parsed = cursor.attempt(TimelineGrammar.axis) {
          axis = parsed
        } else if inset == nil, let parsed = cursor.attempt(Self.inset) {
          inset = parsed
        } else {
          break
        }
      }
      items.append([name, axis, inset])
    } while cursor.consumeComma()
    let initialInset = SpecifiedValue.list([.keyword("auto")])
    return TimelineGrammar.longhandLists(
      items, initial: [.keyword("none"), .keyword("block"), initialInset])
  }

  /// `[ auto | <length-percentage> ]{1,2}`: the start inset, then the end
  /// one when it differs.
  private static func inset(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var sides: [SpecifiedValue] = []
    while sides.count < 2, let side = ValueGrammar.lengthPercentageOrAuto(&cursor) {
      sides.append(side)
    }
    return sides.isEmpty ? nil : .list(sides)
  }
}
