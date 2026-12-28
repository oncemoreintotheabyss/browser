/// `timeline-scope`: `none | all | <dashed-ident>#`, initially `none`, not
/// inherited; the named timelines a subtree can see from its descendants:
/// [Scroll-driven Animations 1](https://drafts.csswg.org/scroll-animations-1/#propdef-timeline-scope).
/// Nothing animates yet, and `StyleOutput` does not carry it.
enum TimelineScopeProperty {
  static let property = UncarriedProperty(name: "timeline-scope", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property) { cursor in
    ValueGrammar.keyword(&cursor, ["all", "none"])
      ?? TimelineGrammar.list(&cursor, TimelineGrammar.dashedIdent)
  }
}
