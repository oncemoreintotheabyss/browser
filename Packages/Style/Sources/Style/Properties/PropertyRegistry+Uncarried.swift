extension PropertyRegistry {
  /// The property names Style parses and cascades whose longhands
  /// `StyleOutput` does not carry yet (`UncarriedProperty`). A property
  /// moves to `definitions` once `StyleOutput` has a place for it.
  ///
  /// One entry per line, in alphabetical order.
  static let uncarriedDefinitions: [String: PropertyDefinition] = [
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
  ]

  /// The longhands of `uncarriedDefinitions`, by name, for `all`.
  static let uncarriedLonghands: [PropertyID] = Set(
    uncarriedDefinitions.values.flatMap(\.longhands)
  ).sorted { $0.name < $1.name }
}
