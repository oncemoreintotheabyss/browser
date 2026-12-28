extension PropertyRegistry {
  /// The property names Style parses and cascades whose longhands
  /// `StyleOutput` does not carry yet (`UncarriedProperty`). A property
  /// moves to `definitions` once `StyleOutput` has a place for it.
  ///
  /// One entry per line, in alphabetical order.
  static let uncarriedDefinitions: [String: PropertyDefinition] = [
    "animation-range": AnimationRangeProperties.animationRange,
    "animation-range-end": AnimationRangeProperties.animationRangeEnd,
    "animation-range-start": AnimationRangeProperties.animationRangeStart,
    "color-interpolation-filters": ColorInterpolationFiltersProperty.definition,
    "flood-color": FloodProperties.floodColor,
    "flood-opacity": FloodProperties.floodOpacity,
    "lighting-color": LightingColorProperty.definition,
    "math-depth": MathDepthProperty.definition,
    "math-shift": MathShiftProperty.definition,
    "math-style": MathStyleProperty.definition,
    "offset": OffsetShorthand.definition,
    "offset-anchor": OffsetAnchorProperty.definition,
    "offset-distance": OffsetDistanceProperty.definition,
    "offset-path": OffsetPathProperty.definition,
    "offset-position": OffsetPositionProperty.definition,
    "offset-rotate": OffsetRotateProperty.definition,
    "overflow-anchor": OverflowAnchorProperty.definition,
    "overscroll-behavior": OverscrollProperties.overscrollBehavior,
    "overscroll-behavior-block": OverscrollProperties.overscrollBehaviorBlock,
    "overscroll-behavior-inline": OverscrollProperties.overscrollBehaviorInline,
    "overscroll-behavior-x": OverscrollProperties.overscrollBehaviorX,
    "overscroll-behavior-y": OverscrollProperties.overscrollBehaviorY,
    "overscroll-container-type": OverscrollProperties.overscrollContainerType,
    "scroll-timeline": ScrollTimelineProperties.scrollTimeline,
    "scroll-timeline-axis": ScrollTimelineProperties.scrollTimelineAxis,
    "scroll-timeline-name": ScrollTimelineProperties.scrollTimelineName,
    "scrollbar-color": ScrollbarProperties.scrollbarColor,
    "scrollbar-width": ScrollbarProperties.scrollbarWidth,
    "text-size-adjust": TextSizeAdjustProperty.definition,
    "timeline-scope": TimelineScopeProperty.definition,
    "view-timeline": ViewTimelineProperties.viewTimeline,
    "view-timeline-axis": ViewTimelineProperties.viewTimelineAxis,
    "view-timeline-inset": ViewTimelineProperties.viewTimelineInset,
    "view-timeline-name": ViewTimelineProperties.viewTimelineName,
    "will-change": WillChangeProperty.definition,
  ]

  /// The longhands of `uncarriedDefinitions`, by name, for `all`.
  static let uncarriedLonghands: [PropertyID] = Set(
    uncarriedDefinitions.values.flatMap(\.longhands)
  ).sorted { $0.name < $1.name }
}
