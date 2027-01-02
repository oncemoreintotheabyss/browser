extension PropertyRegistry {
  /// The Compatibility Standard's legacy name aliases, section 6.1: each name parses as the
  /// property it stands for.
  ///
  /// One entry per line, in alphabetical order.
  static let legacyAliases: [String: PropertyDefinition] = [
    "-webkit-align-content": FlexProperties.alignContent,
    "-webkit-align-items": FlexProperties.alignItems,
    "-webkit-align-self": FlexProperties.alignSelf,
    "-webkit-background-clip": BackgroundProperties.backgroundClip,
    "-webkit-flex": FlexShorthands.flex,
    "-webkit-flex-basis": FlexProperties.flexBasis,
    "-webkit-flex-direction": FlexProperties.flexDirection,
    "-webkit-flex-flow": FlexShorthands.flexFlow,
    "-webkit-flex-grow": FlexProperties.flexGrow,
    "-webkit-flex-shrink": FlexProperties.flexShrink,
    "-webkit-flex-wrap": FlexProperties.flexWrap,
    "-webkit-justify-content": FlexProperties.justifyContent,
    "-webkit-order": FlexProperties.order,
    "-webkit-transform": TransformProperties.transform,
    "-webkit-transform-origin": TransformOriginProperty.definition,
  ]
}
