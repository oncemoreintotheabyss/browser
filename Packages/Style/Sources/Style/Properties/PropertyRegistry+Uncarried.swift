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
    "cue": CueProperties.cue,
    "cue-after": CueProperties.cueAfter,
    "cue-before": CueProperties.cueBefore,
    "offset": OffsetShorthand.definition,
    "offset-path": OffsetPathProperty.definition,
    "page": PageProperty.definition,
    "pause": PauseProperties.shorthand("pause"),
    "pause-after": PauseProperties.definition("pause", "after"),
    "pause-before": PauseProperties.definition("pause", "before"),
    "rest": PauseProperties.shorthand("rest"),
    "rest-after": PauseProperties.definition("rest", "after"),
    "rest-before": PauseProperties.definition("rest", "before"),
    "scroll-initial-target": ScrollInitialTargetProperty.definition,
    "scroll-margin": ScrollMarginProperties.scrollMargin,
    "scroll-margin-block": ScrollMarginProperties.scrollMarginBlock,
    "scroll-margin-block-end": ScrollMarginProperties.definition("block-end"),
    "scroll-margin-block-start": ScrollMarginProperties.definition("block-start"),
    "scroll-margin-bottom": ScrollMarginProperties.definition("bottom"),
    "scroll-margin-inline": ScrollMarginProperties.scrollMarginInline,
    "scroll-margin-inline-end": ScrollMarginProperties.definition("inline-end"),
    "scroll-margin-inline-start": ScrollMarginProperties.definition("inline-start"),
    "scroll-margin-left": ScrollMarginProperties.definition("left"),
    "scroll-margin-right": ScrollMarginProperties.definition("right"),
    "scroll-margin-top": ScrollMarginProperties.definition("top"),
    "scroll-padding": ScrollPaddingProperties.scrollPadding,
    "scroll-padding-block": ScrollPaddingProperties.scrollPaddingBlock,
    "scroll-padding-block-end": ScrollPaddingProperties.definition("block-end"),
    "scroll-padding-block-start": ScrollPaddingProperties.definition("block-start"),
    "scroll-padding-bottom": ScrollPaddingProperties.definition("bottom"),
    "scroll-padding-inline": ScrollPaddingProperties.scrollPaddingInline,
    "scroll-padding-inline-end": ScrollPaddingProperties.definition("inline-end"),
    "scroll-padding-inline-start": ScrollPaddingProperties.definition("inline-start"),
    "scroll-padding-left": ScrollPaddingProperties.definition("left"),
    "scroll-padding-right": ScrollPaddingProperties.definition("right"),
    "scroll-padding-top": ScrollPaddingProperties.definition("top"),
    "scroll-snap-align": ScrollSnapProperties.scrollSnapAlign,
    "scroll-snap-stop": ScrollSnapProperties.scrollSnapStop,
    "scroll-snap-type": ScrollSnapProperties.scrollSnapType,
    "scroll-timeline": ScrollTimelineProperties.scrollTimeline,
    "scroll-timeline-axis": ScrollTimelineProperties.scrollTimelineAxis,
    "scroll-timeline-name": ScrollTimelineProperties.scrollTimelineName,
    "speak": SpeakProperties.speak,
    "speak-as": SpeakProperties.speakAs,
    "timeline-scope": TimelineScopeProperty.definition,
    "view-timeline": ViewTimelineProperties.viewTimeline,
    "view-timeline-axis": ViewTimelineProperties.viewTimelineAxis,
    "view-timeline-inset": ViewTimelineProperties.viewTimelineInset,
    "view-timeline-name": ViewTimelineProperties.viewTimelineName,
    "voice-balance": VoiceProperties.voiceBalance,
    "voice-duration": VoiceProperties.voiceDuration,
    "voice-family": VoiceFamilyProperty.definition,
    "voice-pitch": VoicePitchProperties.voicePitch,
    "voice-range": VoicePitchProperties.voiceRange,
    "voice-rate": VoiceProperties.voiceRate,
    "voice-stress": VoiceProperties.voiceStress,
    "voice-volume": VoiceProperties.voiceVolume,
    "will-change": WillChangeProperty.definition,
  ]

  /// The longhands of `uncarriedDefinitions`, by name, for `all`.
  static let uncarriedLonghands: [PropertyID] = Set(
    uncarriedDefinitions.values.flatMap(\.longhands)
  ).sorted { $0.name < $1.name }
}
