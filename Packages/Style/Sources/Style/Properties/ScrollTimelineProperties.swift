/// `scroll-timeline-name`, `scroll-timeline-axis`, and their shorthand
/// `scroll-timeline`, which name a scroll container's progress as a
/// timeline:
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/#propdef-scroll-timeline).
/// None inherit. Nothing animates yet, and `StyleOutput` does not carry them.
enum ScrollTimelineProperties {
  static let nameProperty = UncarriedProperty(name: "scroll-timeline-name", isInherited: false)
  static let axisProperty = UncarriedProperty(name: "scroll-timeline-axis", isInherited: false)

  /// `[ none | <dashed-ident> ]#`, initially `none`.
  static let scrollTimelineName = PropertyDefinition.uncarried(nameProperty, TimelineGrammar.names)

  /// `[ block | inline | x | y ]#`, initially `block`.
  static let scrollTimelineAxis = PropertyDefinition.uncarried(axisProperty, TimelineGrammar.axes)

  /// `[ <'scroll-timeline-name'> <'scroll-timeline-axis'>? ]#`.
  static let scrollTimeline = PropertyDefinition(
    longhands: [.uncarried(nameProperty), .uncarried(axisProperty)]
  ) { cursor in
    var items: [[SpecifiedValue?]] = []
    repeat {
      guard let name = TimelineGrammar.name(&cursor) else { return nil }
      items.append([name, cursor.attempt(TimelineGrammar.axis)])
    } while cursor.consumeComma()
    return TimelineGrammar.longhandLists(items, initial: [.keyword("none"), .keyword("block")])
  }
}
